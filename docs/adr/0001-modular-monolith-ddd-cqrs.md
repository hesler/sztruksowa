# ADR 0001: Modularny monolit z DDD i CQRS

Status: przyjęty

## Kontekst

Aplikacja ma być prosta, ale chcemy ćwiczyć DDD, CQRS i SOLID oraz mieć strukturę, którą agenci AI mogą bezpiecznie rozszerzać.

## Decyzja

- Jeden deployowalny monolit podzielony na konteksty w `app/contexts/`.
- Warstwy: `domain`, `application` (komendy i zapytania), `infrastructure`, `ui`.
- CQRS "lite": rozdzielone ścieżki kodu, ta sama baza.
- Granice wymusza Packwerk w CI.
- Bez frameworków typu Rails Event Store czy dry-rb na starcie. Prosty command bus i event bus w `app/shared/`.

## Konsekwencje

- Więcej plików i klas niż w "Rails way"; w zamian wyraźne granice i testowalność.
- Modele ActiveRecord są szczegółem infrastruktury, nie modelem domeny.
- Gdy reguły okażą się zbyt ciężkie dla prostych CRUD-ów, zapisujemy wyjątek w nowym ADR zamiast cicho łamać zasadę.
