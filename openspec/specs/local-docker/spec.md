# local-docker Specification

## Purpose

Lets a developer run the application on their own machine with Docker alone, without installing Ruby, Node or PostgreSQL, and run the project checks in the same containers.

## Requirements

### Requirement: The app starts with one command
The system SHALL start the whole application, with its database, through `docker compose up`, and SHALL answer on `http://localhost:3000` on the host machine.

#### Scenario: First start on a clean machine
- **GIVEN** Docker is installed and no containers or volumes of the project exist
- **WHEN** the developer runs `docker compose up`
- **THEN** the database is created and migrated, the stylesheet is built, and the notes page opens at `http://localhost:3000`

#### Scenario: Start while the database is not ready
- **GIVEN** the database container is still starting
- **WHEN** the app container starts
- **THEN** it waits until the database accepts connections instead of failing

#### Scenario: Later start
- **GIVEN** the containers were stopped after a first start
- **WHEN** the developer runs `docker compose up` again
- **THEN** pending migrations are applied and the app answers again without re-creating data

### Requirement: Data survives restarts
The system SHALL keep the database and the uploaded files in named Docker volumes, so notes and their images are still there after the containers are stopped and started again.

#### Scenario: Note with an image after restart
- **GIVEN** a note with an image was created through the browser
- **WHEN** the developer runs `docker compose down` and then `docker compose up`
- **THEN** the note is listed and its image is still shown

#### Scenario: Deliberate reset
- **WHEN** the developer runs `docker compose down --volumes`
- **THEN** the database and the uploaded files are removed and the next start is a clean first start

### Requirement: Credentials stay out of git
The system SHALL configure the app container through environment variables and SHALL NOT commit `config/master.key`, `.env` files or real secrets; the database credentials in `compose.yaml` are local-only values.

#### Scenario: Image build context
- **WHEN** the image is built
- **THEN** `config/master.key`, `.env*`, `.git`, logs and `tmp` are not part of the build context

### Requirement: Checks run in the container
The system SHALL allow `bin/rspec` and `bin/ci` to run inside the app container against the Compose database, without changing the behavior of `bin/ci` or of the GitLab and GitHub pipelines.

#### Scenario: Running the full check
- **GIVEN** the stack is up or can be started
- **WHEN** the developer runs the documented `docker compose run` command for `bin/ci`
- **THEN** the same steps as on the host run and the exit code reports the result

#### Scenario: Tests do not touch development data
- **WHEN** the checks run in the container
- **THEN** they use the test database and leave the development notes untouched

### Requirement: The setup is documented
The system SHALL document starting, stopping, resetting, viewing logs and running checks with Docker in `README.md` and `docs/docker.md`, in English.

#### Scenario: Reading the README
- **WHEN** a developer opens `README.md`
- **THEN** a "Run with Docker" section shows the start command, the URL and a link to `docs/docker.md`
