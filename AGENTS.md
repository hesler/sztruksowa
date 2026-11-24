# AGENTS.md

Sztruksowa: aplikacja Rails (modularny monolit) budowana wg DDD + CQRS + SOLID. Ten plik jest instrukcją dla każdego agenta AI pracującego w repo. Trzymaj go krótkim; szczegóły są w `docs/`.

## Stack

Ruby 3.4 / Rails 8.1, PostgreSQL, Hotwire (Turbo + Stimulus), importmap, Propshaft, Tailwind CSS v4, ViewComponent, ActiveStorage (dysk lokalny), RSpec + FactoryBot, Playwright (E2E), Packwerk. Aplikacja działa tylko lokalnie.

## Środowisko

- Przed pracą: `rvm use` i `nvm use` (domyślne wersje w shellu są inne).
- Używaj `bin/rails`, `bin/rspec`, `bin/rubocop` (alias `rails` nie działa w skryptach).
- Serwer: `bin/dev`. Baza: PostgreSQL 17 z brew na porcie 5432.

## Komendy

| Co | Komenda |
|---|---|
| Wszystkie sprawdzenia (jak CI) | `bin/ci` |
| Testy | `bin/rspec` / `bin/rspec spec/ścieżka_spec.rb:LINIA` |
| Styl | `bin/rubocop -a` |
| Granice kontekstów | `bin/packwerk check` |
| Bezpieczeństwo | `bin/brakeman`, `bin/bundler-audit`, `bin/importmap audit` |

Zadanie jest skończone dopiero, gdy `bin/ci` przechodzi.

## Architektura (skrót; pełna wersja: `docs/architecture/README.md`)

- Kod domenowy żyje w `app/contexts/<kontekst>/`, wspólne rzeczy w `app/shared/`.
- Warstwy w kontekście: `domain/` (reguły, bez ActiveRecord), `application/commands|queries/`, `infrastructure/` (modele AR, repozytoria), `ui/` (kontrolery, widoki ERB, komponenty).
- Zależności: `ui` → `application` → `domain`; `infrastructure` implementuje porty z `domain`/`application`. `domain` nie zna Rails ani AR.
- Komenda zmienia stan i nic nie zwraca poza wynikiem; zapytanie czyta i nie ma efektów ubocznych.
- Konteksty komunikują się przez publiczne API (`app/contexts/<k>/public/`) lub eventy domenowe, nigdy przez cudze modele AR. Pilnuje tego Packwerk.
- Kontroler jest cienki: parsuje parametry, woła komendę lub zapytanie, wybiera odpowiedź (Turbo Stream lub HTML).
- Decyzje architektoniczne: `docs/adr/`. Zmieniasz zasadę, piszesz nowy ADR.

## UI

Tailwind + ViewComponent + Turbo, Stimulus tylko do drobnych zachowań. Zasady i tokeny: `docs/ui-guide.md`. Nie dopisuj ad hoc kolorów ani rozmiarów, korzystaj z tokenów z `@theme`.

## Testy

TDD: najpierw failujący test, potem kod. Zasady: `docs/testing.md`. Testy E2E (Playwright) tylko dla krytycznych ścieżek użytkownika, w `e2e/`.

## Workflow

- Zachowanie systemu opisuje OpenSpec (`openspec/`). Nie implementuj funkcji bez zmiany/specu; spec jest źródłem prawdy, a `tasks.md` listą kroków.
- Praca na gałęzi, nigdy bezpośrednio na `main`. Mały, skupiony PR. Opis PR i commity po polsku lub angielsku, ale spójnie w jednym PR.
- Merge tylko po zielonym CI i dopiero na wyraźne polecenie użytkownika.
- Nie commituj sekretów (`config/master.key`, `.env`).

## Czego nie robić

- Nie omijaj Packwerka (`# packwerk:ignore`, `todo`) bez zgody użytkownika.
- Nie wyłączaj reguł RuboCop/Brakeman, żeby przepchnąć kod.
- Nie dodawaj gemów bez uzasadnienia w PR.
- Nie wołaj `ActiveRecord` z warstwy `domain/` ani z widoków.
