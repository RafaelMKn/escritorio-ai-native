# Contribuindo com o Escritório AI Native

Obrigado pelo interesse em contribuir!

## Fluxo de trabalho

1. Abra ou escolha uma issue descrevendo o problema ou a melhoria.
2. Crie uma branch curta a partir de `main` (`feat/...`, `fix/...`, `docs/...`).
3. Mantenha commits pequenos, claros e assinados com **DCO** (`git commit -s`), garantindo que o trailer `Signed-off-by` corresponda ao autor do commit.
4. Nunca inclua dados pessoais, caminhos locais da sua máquina, tokens ou arquivos `agents.json` reais.
5. Abra um Pull Request preenchendo o template padrão.

## Padrões técnicos

- **GDScript**: tipagem explícita sempre que possível, sem warnings no Godot 4 e compatível com `gdlint`.
- **Zero hardcode pessoal**: qualquer agente de teste deve ficar em `agents.example.json` com nomes puramente fictícios.
- **CI verde obrigatório**: `ci.yml`, `seguranca.yml` e `pr-governanca.yml` devem passar antes do merge.

## Validação local

```bash
bash scripts/ci/gitleaks_check.sh
```
