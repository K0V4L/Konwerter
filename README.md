# Konwerter

Natywna aplikacja macOS do eksportu plików CSV i XML do skoroszytu Excel (`.xlsx`).

## Uruchomienie

Wymagany jest macOS 13 lub nowszy oraz Swift 5.9+:

```sh
swift run Konwerter
```

Wybierz plik CSV lub XML, a następnie miejsce zapisu skoroszytu. CSV jest odczytywany z
uwzględnieniem cudzysłowów, separatorów przecinek/średnik/tabulator, wielowierszowych pól,
BOM UTF-8/UTF-16 i kodowania Windows-1252. XML obsługuje format Siemeca zgodny z próbką:
urządzenia pomiarowe i zbiorcze, punkty odczytu, lokalizacje oraz komunikatory trafiają do
oddzielnych arkuszy. Inne schematy XML nie są automatycznie spłaszczane.

Testy:

```sh
swift run ConverterCoreChecks
```
