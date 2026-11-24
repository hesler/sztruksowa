# Testowanie

## Rodzaje testów

| Co | Gdzie | Uwagi |
|---|---|---|
| Domena | `spec/contexts/<k>/domain/` | Bez bazy i Rails (`require "spec_helper"`), najszybsze |
| Handlery i zapytania | `spec/contexts/<k>/application/` | Z bazą, przez repozytoria |
| Komponenty | `spec/components/` lub `spec/contexts/<k>/ui/` | `render_inline` |
| Request | `spec/requests/` | Kontroler + Turbo/HTML, bez przeglądarki |
| E2E | `e2e/` | Playwright, tylko krytyczne ścieżki |

Struktura `spec/` odzwierciedla `app/`.

## Zasady

- TDD: czerwony test, minimalny kod, refaktor.
- Test opisuje zachowanie ("when the order is empty it rejects"), nie implementację.
- Mockujemy porty (granice), nie klasy domenowe.
- Fabryki FactoryBot małe i minimalne; dane specyficzne dla przypadku w teście.
- Test nie zależy od kolejności ani od globalnego stanu.
- Brak `sleep`; w E2E czekamy na stan UI (auto-waiting Playwrighta).

## E2E (Playwright)

- Node 22 (`nvm use`), konfiguracja w `e2e/`.
- Dane przez `bin/rails runner` lub endpoint dostępny tylko w `test`, nie przez UI.
- Serwer testowy na `RAILS_ENV=test` i osobnym porcie.
- Do ustalenia w trakcie wdrażania agenta `e2e-writer`.
