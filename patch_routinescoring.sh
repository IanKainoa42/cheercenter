cat << 'PATCH' > RoutineScoring.patch
--- CheerCenter/Features/Scoring/Views/RoutineScoringView.swift
+++ CheerCenter/Features/Scoring/Views/RoutineScoringView.swift
@@ -160,20 +160,18 @@
             var plan = updatedPlans[i]
             let categorySkills = skills.filter { skillMatchesCategory($0, category: plan.type) }

-            // Aggregate skills by name
-            let grouped = Dictionary(grouping: categorySkills) { $0.name ?? "Unknown Skill" }
-            let aggregatedSkills = grouped.map { name, instances -> AggregatedSkill in
-                // instances is guaranteed non-empty by Dictionary(grouping:)
-                let first = instances[0]
-                let totalParticipants = instances.reduce(0) { $0 + ($1.athletes?.count ?? 0) }
-                let totalStuntGroups = instances.reduce(0) { $0 + ($1.stuntGroups?.count ?? 0) }
-                return AggregatedSkill(
-                    name: name,
-                    difficulty: first.difficulty ?? "",
-                    participantCount: totalParticipants,
-                    stuntGroupsCount: totalStuntGroups
-                )
+            // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:) + filter + reduce
+            var aggregatedData: [String: (participants: Int, groups: Int, first: Skill)] = [:]
+            for skill in categorySkills {
+                let name = skill.name ?? "Unknown Skill"
+                var data = aggregatedData[name] ?? (participants: 0, groups: 0, first: skill)
+                data.participants += skill.athletes?.count ?? 0
+                data.groups += skill.stuntGroups?.count ?? 0
+                aggregatedData[name] = data
             }
+            let aggregatedSkills = aggregatedData.map { name, data in
+                AggregatedSkill(name: name, difficulty: data.first.difficulty ?? "", participantCount: data.participants, stuntGroupsCount: data.groups)
+            }

             // Sort skills by difficulty (descending) to fill elite slots first
             let sortedSkills = aggregatedSkills.sorted { s1, s2 in
PATCH
patch CheerCenter/Features/Scoring/Views/RoutineScoringView.swift < RoutineScoring.patch
