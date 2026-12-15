# notes Specification

## Purpose

Lets a person keep short text notes: write them, read them in a list, change them and throw them away, with the list staying up to date across open browser tabs.

## Requirements

### Requirement: Notes are listed newest first
The system SHALL show all notes on the home page, ordered by creation time with the newest first, and SHALL show an empty-state message when there are no notes.

#### Scenario: Notes exist
- **GIVEN** two notes, "First" created before "Second"
- **WHEN** the person opens the home page
- **THEN** "Second" appears above "First", each with its title and body

#### Scenario: No notes
- **GIVEN** no notes exist
- **WHEN** the person opens the home page
- **THEN** an empty-state message is shown and a way to create a note is offered

### Requirement: A note can be created
The system SHALL let a person create a note with a required title and an optional body, and SHALL show the new note in the list without a full page reload.

#### Scenario: Valid note
- **WHEN** the person submits the form with title "Buy milk" and body "2 liters"
- **THEN** the note appears at the top of the list, the form is cleared, and the rest of the page is not reloaded

#### Scenario: Title missing
- **WHEN** the person submits the form with a blank title
- **THEN** no note is created and the form is shown again with a message that the title is required, keeping what the person typed

### Requirement: Note content is limited in size
The system SHALL reject a title longer than 120 characters and a body longer than 10000 characters, and SHALL remove leading and trailing whitespace from the title.

#### Scenario: Title too long
- **WHEN** the person submits a title of 121 characters
- **THEN** no note is created and the form explains that the title is too long

#### Scenario: Title with surrounding whitespace
- **WHEN** the person submits the title "  Buy milk  "
- **THEN** the note is saved with the title "Buy milk"

### Requirement: A note can be edited
The system SHALL let a person edit the title and body of an existing note in place, and SHALL apply the same validation as when creating.

#### Scenario: Valid edit
- **GIVEN** a note titled "Buy milk"
- **WHEN** the person opens the edit form, changes the title to "Buy oat milk" and saves
- **THEN** the list shows "Buy oat milk" for that note in the same position and the form is closed

#### Scenario: Invalid edit
- **GIVEN** a note titled "Buy milk"
- **WHEN** the person clears the title and saves
- **THEN** the note is unchanged and the form shows that the title is required

#### Scenario: Cancel editing
- **WHEN** the person cancels the edit form
- **THEN** the note is shown again exactly as before

### Requirement: A note can be deleted
The system SHALL let a person delete a note and SHALL remove it from the list without a full page reload.

#### Scenario: Delete a note
- **GIVEN** a note titled "Buy milk"
- **WHEN** the person deletes it
- **THEN** it disappears from the list and opening its address shows that the note was not found

### Requirement: Unknown notes are reported
The system SHALL respond with a not-found page when a person opens, edits or deletes a note that does not exist.

#### Scenario: Missing note
- **WHEN** the person opens the address of a note that does not exist
- **THEN** a not-found response is returned and nothing is changed

### Requirement: Other open tabs stay in sync
The system SHALL update the notes list in every open browser tab when a note is created, edited or deleted, without the person reloading.

#### Scenario: Created in another tab
- **GIVEN** the home page is open in two tabs
- **WHEN** a note is created in the first tab
- **THEN** the second tab shows the new note at the top without a reload

#### Scenario: Deleted in another tab
- **GIVEN** the home page is open in two tabs showing a note
- **WHEN** the note is deleted in the first tab
- **THEN** the note disappears from the second tab without a reload
