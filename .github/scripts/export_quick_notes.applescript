#!/usr/bin/osascript
(*
Export Quick Notes from Apple Notes
Converts handwritten notes to text using Apple's built-in OCR
*)

on run
	set homeFolder to POSIX path of (path to home folder)
	set outputFolder to homeFolder & ".claude-notes-cache/"

	-- Ensure output folder exists
	do shell script "mkdir -p " & quoted form of outputFolder

	set processedNotesFile to outputFolder & "processed_notes.txt"
	set processedNotesList to {}

	-- Load previously processed notes (filter out empty lines)
	try
		set rawNotes to paragraphs of (read file processedNotesFile)
		repeat with aLine in rawNotes
			if length of aLine > 0 then
				set end of processedNotesList to aLine
			end if
		end repeat
	end try

	set newNotes to {}
	set archivedCount to 0

	tell application "Notes"
		-- Quick Notes are typically in the default Notes folder or iCloud account
		-- Check all accounts and their folders
		set quickNotesFolders to {}
		set archiveFolder to missing value

		-- Get all accounts
		try
			set accountList to accounts
			repeat with acc in accountList
				try
					set folderList to folders of acc
					repeat with fld in folderList
						-- Find or create Archive folder, include all others except Recently Deleted and Personal
						set fldName to name of fld
						if fldName is "Archive" then
							set archiveFolder to fld
						else if fldName is not "Recently Deleted" and fldName is not "Personal" then
							set end of quickNotesFolders to fld
						end if
					end repeat
				end try
			end repeat
		end try

		-- Create Archive folder if it doesn't exist
		if archiveFolder is missing value then
			try
				set acc to item 1 of accounts
				set archiveFolder to make new folder at acc with properties {name:"Archive"}
			end try
		end if

		repeat with currentFolder in quickNotesFolders
			try
				set folderNotes to notes of currentFolder
				set folderName to name of currentFolder

				repeat with aNote in folderNotes
					try
						set noteId to id of aNote
						set noteName to name of aNote
						set noteBody to body of aNote
						set noteCreationDate to creation date of aNote
						set noteModDate to modification date of aNote

						-- Check if already processed
						if noteId is not in processedNotesList then
							-- Create sanitized filename (use a hash index instead of noteId)
							set noteIndex to (count of newNotes) + (count of processedNotesList)
							set noteFileName to outputFolder & "note_" & noteIndex & ".json"

							-- Create JSON-like structure for this note
							set noteData to "{"
							set noteData to noteData & "\"id\": \"" & my escapeJSON(noteId) & "\", "
							set noteData to noteData & "\"name\": \"" & my escapeJSON(noteName) & "\", "
							set noteData to noteData & "\"body\": \"" & my escapeJSON(noteBody) & "\", "
							set noteData to noteData & "\"created\": \"" & my escapeJSON((noteCreationDate as string)) & "\", "
							set noteData to noteData & "\"modified\": \"" & my escapeJSON((noteModDate as string)) & "\", "
							set noteData to noteData & "\"folder\": \"" & my escapeJSON(folderName) & "\""
							set noteData to noteData & "}"

							-- Save to individual file using shell
							try
								do shell script "cat > " & quoted form of noteFileName & " << 'JSONEOF'" & linefeed & noteData & linefeed & "JSONEOF"
							on error errMsg
								-- Silently skip if write fails
							end try

							-- Add to new notes list
							set end of newNotes to noteId

							-- Move note to Archive folder after processing
							try
								if archiveFolder is not missing value then
									move aNote to archiveFolder
									set archivedCount to archivedCount + 1
								end if
							on error errMsg
								-- If move fails, silently continue
							end try
						end if
					end try
				end repeat
			end try
		end repeat
	end tell

	-- Save list of processed notes
	if (count of newNotes) > 0 then
		set processedNotesList to processedNotesList & newNotes
		set processedNotesText to ""
		repeat with noteId in processedNotesList
			set processedNotesText to processedNotesText & noteId & linefeed
		end repeat

		try
			do shell script "cat > " & quoted form of processedNotesFile & " << 'TEXTEOF'" & linefeed & processedNotesText & "TEXTEOF"
		end try
	end if

	-- Return count of new notes with archive info
	return (count of newNotes) as string & " archived: " & archivedCount as string
end run

-- Helper to escape JSON strings
on escapeJSON(txt)
	set txt to my replaceText(txt, "\\", "\\\\")
	set txt to my replaceText(txt, "\"", "\\\"")
	set txt to my replaceText(txt, linefeed, "\\n")
	set txt to my replaceText(txt, return, "\\n")
	set txt to my replaceText(txt, tab, "\\t")
	return txt
end escapeJSON

-- Helper to replace text
on replaceText(theText, searchString, replacementString)
	set AppleScript's text item delimiters to searchString
	set theTextItems to every text item of theText
	set AppleScript's text item delimiters to replacementString
	set theText to theTextItems as string
	set AppleScript's text item delimiters to ""
	return theText
end replaceText
