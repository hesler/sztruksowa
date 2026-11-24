# Architektura

Modularny monolit w Rails. Każdy **kontekst** (bounded context) to samodzielny fragment domeny z własnym językiem i modelem. Uzasadnienia decyzji są w [`docs/adr/`](../adr/).

## Układ katalogów

```
app/
  contexts/                 # korzeń autoloadu: Orders::Domain::Order == app/contexts/orders/domain/order.rb
    <kontekst>/
      package.yml           # Packwerk: zależności i publiczne API
      public/               # jedyne rzeczy dostępne dla innych kontekstów
      domain/               # agregaty, value objects, eventy, serwisy domenowe, porty (interfejsy)
      application/
        commands/           # Command (dane) + Handler (logika use-case'u)
        queries/            # Query + read-model (struct/hash), tylko odczyt
      infrastructure/       # modele ActiveRecord, repozytoria, adaptery ActiveStorage
      ui/                   # kontrolery, widoki ERB, ViewComponent, kontrolery Stimulus
  shared/                   # command bus, event bus, bazowe klasy, typy wspólne
```

`ui/` i widoki nadal muszą pasować do konwencji Rails (ścieżki widoków, routing). Szczegóły tego, jak to zrobić w pierwszej funkcji, powstaną w ADR po walking skeletonie.

## Zasady zależności

```
ui  ──►  application  ──►  domain  ◄──  infrastructure
```

- `domain` nie zależy od niczego poza Rubym (żadnego Rails, AR, ActiveSupport poza podstawami).
- `application` orkiestruje: ładuje agregat przez port, wywołuje logikę domenową, zapisuje, publikuje eventy.
- `infrastructure` implementuje porty (np. `OrderRepository`) na ActiveRecord.
- `ui` woła tylko `application` (komendy i zapytania).

## CQRS

- **Komenda**: niezmienny obiekt z intencją (`PlaceOrder.new(...)`) + handler. Zwraca prosty wynik (sukces lub błędy walidacji). Zmienia stan przez repozytorium.
- **Zapytanie**: obiekt z parametrami + klasa wykonująca. Czyta bezpośrednio z bazy (SQL lub AR w `infrastructure`) do read-modeli. Nie używa agregatów.
- Ta sama baza dla odczytu i zapisu. Rozdzielamy modele i ścieżki kodu, nie infrastrukturę.

## Komunikacja między kontekstami

1. Synchronicznie: przez klasę z `public/` (Packwerk wymusza granice).
2. Asynchronicznie: eventy domenowe publikowane przez event bus (`ActiveSupport::Notifications`), obsługa w handlerach innych kontekstów.

## Hotwire

Kontroler zwraca HTML albo Turbo Stream. Aktualizacje wielu klientów przez broadcasty Turbo wywołujemy z warstwy `application` lub `ui` (handler eventu), nie z modeli AR.

## SOLID w praktyce

- **S**: jeden handler = jeden use-case; jeden komponent = jedna odpowiedzialność.
- **O/L**: nowe zachowanie przez nowy handler lub implementację portu, bez edycji istniejących.
- **I**: małe porty (interfejsy) per potrzeba.
- **D**: `application` zależy od portów, nie od AR. Implementacje wstrzykujemy.

## Wymuszanie

`bin/packwerk check` w CI. Reguły architektury, które da się sprawdzić automatycznie, trafiają do Packwerka lub specu; reszta do review (agent `review-architecture`).
