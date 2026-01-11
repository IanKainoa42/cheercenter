#!/usr/bin/osascript
(*
Export Quick Notes from Apple Notes
Converts handwritten notes to text using Apple's built-in OCR
*)

on run
	set outputFolder to (path to home folder as text) & ".claude-notes-cache:"

	-- Ensure output folder exists
	tell application "System Events"
		if not (exists folder outputFolder) then
			do shell script "mkdir -p " & quoted form of POSIX path of outputFolder
		end if
	end tell

	set processedNotesFile to POSIX path of outputFolder & "processed_notes.txt"
	set processedNotesList to {}

	-- Load previously processed notes
	try
		set processedNotesList to paragraphs of (read POSIX file processedNotesFile)
	end try

	set newNotes to {}

	tell application "Notes"
		-- Quick Notes are in the "Quick Notes" folder
		-- They might also be in "Recently Deleted" or the default folder
		set quickNotesFolders to {}

		try
			set quickNotesFolders to quickNotesFolders & {folder "Quick Notes"}
		end try

		-- Also check default account's notes
		try
			set defaultAccount to default account
			set quickNotesFolders to quickNotesFolders & folders of defaultAccount
		end try

		repeat with currentFolder in quickNotesFolders
			try
				set folderNotes to notes of currentFolder

				repeat with aNote in folderNotes
					set noteId to id of aNote
					set noteName to name of aNote
					set noteBody to body of aNote
					set noteCreationDate to creation date of aNote
					set noteModDate to modification date of aNote

					-- Check if already processed
					if noteId is not in processedNotesList then
						-- Create JSON-like structure for this note
						set noteData to "{"
						set noteData to noteData & "\"id\": \"" & noteId & "\", "
						set noteData to noteData & "\"name\": \"" & my escapeJSON(noteName) & "\", "
						set noteData to noteData & "\"body\": \"" & my escapeJSON(noteBody) & "\", "
						set noteData to noteData & "\"created\": \"" & (noteCreationDate as string) & "\", "
						set noteData to noteData & "\"modified\": \"" & (noteModDate as string) & "\", "
						set noteData to noteData & "\"folder\": \"" & (name of currentFolder) & "\""
						set noteData to noteData & "}"

						-- Save to individual file
						set noteFileName to POSIX path of outputFolder & noteId & ".json"
						set noteFile to open for access POSIX file noteFileName with write permission
						try
							set eof of noteFile to 0
							write noteData to noteFile
							close access noteFile
						on error
							close access noteFile
						end try

						-- Add to new notes list
						set end of newNotes to noteId

						-- Tag the note as processed (add a hashtag)
						try
							set body of aNote to noteBody & "<br/><br/>#processed-by-claude"
						end try
					end if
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

		set processedFile to open for access POSIX file processedNotesFile with write permission
		try
			set eof of processedFile to 0
			write processedNotesText to processedFile
			close access processedFile
		on error
			close access processedFile
		end try
	end if

	-- Return count of new notes
	return (count of newNotes) as string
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
