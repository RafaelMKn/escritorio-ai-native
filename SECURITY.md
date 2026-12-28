# Política de Segurança

## Reportando vulnerabilidades

Se você encontrar uma vulnerabilidade de segurança ou exposição acidental de dados neste repositório:

1. **Não** abra uma issue pública com detalhes exploráveis ou credenciais.
2. Use a aba **Security -> Advisories -> Report a vulnerability** no GitHub para envio privado.
3. Inclua passos mínimos de reprodução e impacto estimado.

## Práticas de segurança do projeto

- Este projeto não requer chaves de API nem segredos para rodar.
- Todo PR e push passa por varredura automatizada com **Gitleaks** em versão fixa verificada por SHA-256.
- Workflows do GitHub Actions usam permissões mínimas somente leitura (`contents: read`) e actions fixadas por commit SHA.
