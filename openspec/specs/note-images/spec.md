# note-images Specification

## Purpose

Lets a person illustrate a note with one image, with clear limits on what kind of file is accepted, and keep that image in step with the note's life.

## Requirements

### Requirement: A note can have one image
The system SHALL let a person attach at most one image when creating a note or later when editing it, and SHALL display the image with the note in the list.

#### Scenario: Create a note with an image
- **WHEN** the person submits a valid title and a PNG image of 200 KB
- **THEN** the note appears in the list with the image shown

#### Scenario: Note without an image
- **WHEN** the person submits a valid title and no file
- **THEN** the note is created and shown without an image

### Requirement: Only supported images are accepted
The system SHALL accept only JPEG, PNG, WebP and GIF images, judged by the real content of the file and not by its name, and SHALL reject any other file.

#### Scenario: Unsupported type
- **WHEN** the person submits a valid title and a PDF file
- **THEN** no note is created and the form explains which image types are accepted

#### Scenario: Wrong extension
- **WHEN** the person submits a text file renamed to "photo.png"
- **THEN** the file is rejected as an unsupported type

### Requirement: Images are limited in size
The system SHALL reject an image larger than 5 MB.

#### Scenario: Image too large
- **WHEN** the person submits a valid title and a 6 MB JPEG
- **THEN** no note is created and the form explains the 5 MB limit

#### Scenario: Image at the limit
- **WHEN** the person submits a valid title and a 5 MB PNG
- **THEN** the note is created with the image

### Requirement: An image can be replaced or removed
The system SHALL let a person replace a note's image with another valid image or remove it while editing, and a failed edit SHALL leave the existing image untouched.

#### Scenario: Replace the image
- **GIVEN** a note with an image
- **WHEN** the person edits it and uploads a different valid image
- **THEN** the note shows the new image and the old image is no longer shown

#### Scenario: Remove the image
- **GIVEN** a note with an image
- **WHEN** the person edits it and chooses to remove the image
- **THEN** the note is shown without an image

#### Scenario: Failed edit keeps the image
- **GIVEN** a note with an image
- **WHEN** the person submits an edit with a blank title and a new image
- **THEN** the edit is rejected and the note still has its original image

### Requirement: Deleting a note deletes its image
The system SHALL discard a note's image when the note is deleted.

#### Scenario: Delete a note with an image
- **GIVEN** a note with an image
- **WHEN** the person deletes the note
- **THEN** the note is gone and its image is no longer reachable

### Requirement: Images are accepted only through the note forms
The system SHALL accept an image only as part of creating or editing a note, and SHALL answer a direct upload request with not found without storing anything.

#### Scenario: Direct upload request
- **WHEN** a client sends a direct upload request
- **THEN** the response is not found and nothing is stored
