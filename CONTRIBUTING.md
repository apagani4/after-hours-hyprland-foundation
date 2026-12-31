# Contribuir

1. Trabaja sobre la rama de desarrollo actual y explica el problema y cómo
   reproducirlo. Mantén cada commit local, pequeño y reversible. Prefijos
   habituales: `fix:`, `feat:`, `test:` y `docs:`, con ámbito si aporta claridad.
2. Ejecuta `./tests/validate.sh` y `git diff --check`. Para plugins, usa
   `noctalia plugins lint integrations/noctalia/plugins` con el binario
   revisado de v5.6.0.
3. Prueba interacción, IPC mutante y capturas exclusivamente en el
   [compositor anidado](docs/development/nested-review.md), con clientes
   sintéticos. Guarda evidencia local fuera de Git.
4. Mantén `settings.toml` y el editor de Noctalia como autoridad para los
   widgets. Una contribución de UI que requiera tocar C++ o cambiar esa
   arquitectura necesita una justificación y pruebas separadas.
5. Registra la procedencia y las condiciones de distribución de cualquier
   recurso nuevo. Sigue [AGENTS.md](AGENTS.md) y los
   [avisos de terceros](THIRD_PARTY_NOTICES.md).
