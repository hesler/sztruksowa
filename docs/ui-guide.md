# UI guide

## Zasady

1. **Tokeny zamiast wartości ad hoc.** Kolory, odstępy, fonty i promienie definiujemy w `@theme` w `app/assets/tailwind/application.css`. Nie używamy wartości arbitralnych (`text-[13px]`, `bg-[#abc]`) bez uzasadnienia.
2. **Komponent, gdy element się powtarza** lub ma logikę (warianty, stany). Komponenty w `app/contexts/<k>/ui/components/` (specyficzne dla kontekstu) lub `app/shared/ui/components/` (wspólne).
3. **Turbo przed JS.** Najpierw Turbo Drive/Frames/Streams. Stimulus tylko dla zachowań czysto klienckich (toggle, focus, auto-submit).
4. **Semantyczny HTML i dostępność.** Prawdziwe `button`/`a`/`label`, widoczny focus, kontrast, nawigacja klawiaturą.
5. **Mobile first.** Warianty `sm:`/`md:` dodają, nie naprawiają.

## Turbo

- Każda część strony aktualizowana niezależnie ma `turbo_frame_tag` z przewidywalnym id (`dom_id`).
- Odpowiedzi na formularze: sukces → Turbo Stream lub redirect, błąd → `422` z ponownie wyrenderowanym formularzem.
- Broadcasty tylko dla danych współdzielonych między klientami.

## Stimulus

Jeden kontroler = jedna odpowiedzialność, nazwy w `kebab-case`, bez logiki biznesowej. Kontrolery kontekstu w `app/contexts/<k>/ui/javascript/`, o ile ścieżka jest dodana do importmapy (decyzja przy pierwszej funkcji).

## Testy UI

- Komponenty: spec ViewComponent (`render_inline`).
- Interakcje Turbo: spec request sprawdzający odpowiedź (HTML/Turbo Stream).
- Krytyczne ścieżki: Playwright (`docs/testing.md`).

## Do uzupełnienia po pierwszej funkcji

Paleta, typografia, layout i biblioteka bazowych komponentów (przycisk, pole formularza, karta, alert).
