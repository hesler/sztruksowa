# ADR 0003: Strategia testów

Status: przyjęty

## Decyzja

- RSpec + FactoryBot. TDD: failujący test przed kodem.
- Piramida: dużo szybkich testów jednostkowych `domain` (bez bazy), testy handlerów i zapytań z bazą, kilka testów request/komponentów, mało testów E2E.
- E2E w Playwright (Node 22) w katalogu `e2e/`, tylko dla krytycznych ścieżek. Uruchamiane osobno od `bin/ci` do czasu, aż będą stabilne.
- Capybara i testy systemowe Rails nie są używane.

## Konsekwencje

- `domain` da się testować bez Rails, więc testy są szybkie.
- Zasady szczegółowe w `docs/testing.md`.
