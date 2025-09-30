#!/usr/bin/env python3
"""Summarize Instruments trace data for quick debugging."""
from __future__ import annotations

import argparse
import json
import plistlib
import sqlite3
from dataclasses import dataclass
from pathlib import Path
from plistlib import UID
from typing import Any, Dict, List, Optional


@dataclass
class FlagSummary:
    label: str
    timestamp_ns: int
    details: Optional[str]

    def to_dict(self) -> Dict[str, Any]:
        return {
            "label": self.label,
            "timestamp_ns": self.timestamp_ns,
            "timestamp_s": round(self.timestamp_ns / 1_000_000_000, 6),
            "details": self.details,
        }


class NSKeyedArchiveDecoder:
    """Minimal decoder for the NSKeyedArchiver format used by Instruments."""

    def __init__(self, objects: List[Any]):
        self._objects = objects
        self._cache: Dict[int, Any] = {}

    def decode_value(self, value: Any) -> Any:
        if isinstance(value, UID):
            return self.decode(value.data)
        if isinstance(value, list):
            return [self.decode_value(item) for item in value]
        if isinstance(value, dict):
            return {self._sanitize_key(self.decode_value(k)): self.decode_value(v) for k, v in value.items()}
        return value

    def decode(self, index: int) -> Any:
        if index in self._cache:
            return self._cache[index]
        obj = self._objects[index]
        result = self._decode_object(obj)
        self._cache[index] = result
        return result

    def _decode_object(self, obj: Any) -> Any:
        if isinstance(obj, dict):
            cls_uid = obj.get("$class")
            if cls_uid is not None:
                cls = self.decode(cls_uid.data)
                name = cls.get("$classname")
                if name in {"NSMutableDictionary", "NSDictionary"}:
                    keys = self.decode_value(obj.get("NS.keys", []))
                    values = self.decode_value(obj.get("NS.objects", []))
                    return {self._sanitize_key(k): v for k, v in zip(keys, values)}
                if name in {"NSMutableArray", "NSArray"}:
                    return self.decode_value(obj.get("NS.objects", []))
                if name in {"NSMutableString", "NSString"}:
                    return obj.get("NS.string", "")
                if name in {"NSMutableData", "NSData"}:
                    data_uid = obj.get("NS.data")
                    if isinstance(data_uid, UID):
                        blob = self._objects[data_uid.data]
                        if isinstance(blob, bytes):
                            return blob
                    return bytes()
                if name == "NSNumber":
                    for key in ("NS.int64", "NS.int32", "NS.double", "NS.bool"):
                        if key in obj:
                            return obj[key]
                    return 0
                if name == "NSDate":
                    return obj.get("NS.time", 0.0)
                # Fallback for unsupported classes
                payload = {self._sanitize_key(k): self.decode_value(v) for k, v in obj.items() if k != "$class"}
                payload["$classname"] = name
                return payload
            # Plain dictionary with primitive keys
            return {self._sanitize_key(self.decode_value(k)): self.decode_value(v) for k, v in obj.items()}
        if isinstance(obj, list):
            return [self.decode_value(item) for item in obj]
        return obj

    @staticmethod
    def _sanitize_key(key: Any) -> Any:
        if isinstance(key, bytes):
            return key.hex()
        if isinstance(key, (list, dict)):
            try:
                return json.dumps(key, default=lambda o: o.hex() if isinstance(o, bytes) else repr(o), sort_keys=True)
            except TypeError:
                return repr(key)
        return key


def load_form_template(path: Path) -> Dict[str, Any]:
    with path.open("rb") as handle:
        archive = plistlib.load(handle)
    decoder = NSKeyedArchiveDecoder(archive["$objects"])
    return {key: decoder.decode_value(value) for key, value in archive["$top"].items()}


def extract_run_summaries(template_root: Dict[str, Any]) -> List[Dict[str, Any]]:
    run_data = template_root.get("com.apple.xray.run.data", {})
    runs = run_data.get("$1", {})
    summaries: List[Dict[str, Any]] = []
    for key, payload in runs.items():
        if not isinstance(key, int) or not isinstance(payload, dict):
            continue
        run_number = key
        run_summary: Dict[str, Any] = {
            "run": run_number,
            "running_time_ns": payload.get("runningTime"),
            "start_time": payload.get("startTime"),
            "target": (payload.get("target") or {}).get("name"),
            "flags": [],
        }
        flags = payload.get("flagList", [])
        run_summary["flags"] = [flag_summary(flag).to_dict() for flag in flags if flag_summary(flag)]
        summaries.append(run_summary)
    return summaries


def flag_summary(flag_payload: Dict[str, Any]) -> Optional[FlagSummary]:
    try:
        header = flag_payload.get("$0", {})
        timing = flag_payload.get("$1", {})
        details = flag_payload.get("$2", {})
        label = header.get("_summary", "")
        timestamp_ns = int(timing.get("_nanoTimestamp"))
        detail_text = details.get("_dataElementStringValue")
        return FlagSummary(label=label, timestamp_ns=timestamp_ns, details=detail_text)
    except Exception:
        return None


def load_run_issues(trace_path: Path) -> List[Dict[str, Any]]:
    issues_path = trace_path / "Trace1.run" / "RunIssues.storedata"
    if not issues_path.exists():
        return []
    con = sqlite3.connect(issues_path)
    try:
        cur = con.cursor()
        cur.execute("SELECT ZMESSAGE FROM ZISSUE")
        return [{"message": row[0]} for row in cur.fetchall()]
    finally:
        con.close()


def summarize(trace_root: Path) -> Dict[str, Any]:
    template_root = load_form_template(trace_root / "form.template")
    run_summaries = extract_run_summaries(template_root)
    issues = load_run_issues(trace_root)
    return {
        "trace_root": str(trace_root),
        "runs": run_summaries,
        "issues": issues,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Summarize Instruments trace data")
    parser.add_argument("trace", nargs="?", default="cc1.trace", help="Path to the .trace bundle directory")
    parser.add_argument("--json", action="store_true", dest="as_json", help="Emit JSON instead of text")
    args = parser.parse_args()

    trace_path = Path(args.trace)
    if not trace_path.exists():
        raise SystemExit(f"Trace path not found: {trace_path}")

    summary = summarize(trace_path)
    if args.as_json:
        print(json.dumps(summary, indent=2, sort_keys=True))
        return

    print(f"Trace: {summary['trace_root']}")
    if summary["issues"]:
        print("Issues:")
        for issue in summary["issues"]:
            print(f"  - {issue['message']}")
    else:
        print("Issues: none")

    for run in summary["runs"]:
        duration_ns = run.get("running_time_ns")
        duration_s = duration_ns / 1_000_000_000 if isinstance(duration_ns, int) else None
        print(f"\nRun {run['run']}")
        if duration_s is not None:
            print(f"  Duration: {duration_s:.3f}s")
        if run.get("target"):
            print(f"  Target: {run['target']}")
        flags = run.get("flags", [])
        if not flags:
            print("  Flags: none")
        else:
            print("  Flags:")
            for flag in flags:
                timestamp = flag.get("timestamp_s")
                ts_display = f"{timestamp:.3f}s" if timestamp is not None else "n/a"
                print(f"    - {flag['label']} at {ts_display}")
                if flag.get("details"):
                    print(f"      details: {flag['details']}")


if __name__ == "__main__":
    main()
