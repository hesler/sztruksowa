# ADR 0002: UI z Tailwind, ViewComponent i Hotwire

Status: przyjęty

## Kontekst

Widoki są w ERB, interakcje przez Turbo i Stimulus, bez Node w runtime. Agenci muszą pisać spójny interfejs.

## Decyzja

- Tailwind CSS v4 przez `tailwindcss-rails` (samodzielne binarium). Tokeny (kolory, odstępy, typografia) w jednym bloku `@theme`.
- ViewComponent dla powtarzalnych elementów UI. Zwykłe partiale tam, gdzie komponent byłby przerostem.
- Turbo Frames/Streams jako domyślny mechanizm interakcji. Stimulus tylko do drobnych zachowań po stronie klienta.
- Zasady szczegółowe w `docs/ui-guide.md`.

## Konsekwencje

- Klasy utility w szablonach; spójność zapewniają komponenty i tokeny, nie arkusze CSS per strona.
- Node jest potrzebny tylko dla Playwrighta (E2E).
