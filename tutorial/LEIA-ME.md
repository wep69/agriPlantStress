# Tutorial completo `agriPlantStress` 1.0.0

Tutorial didático e técnico que percorre **todas as funcionalidades** do pacote
(189 exports, 47 classes S7, 5 métodos S3) sobre **dados sintéticos com
discrepâncias plantadas**, com a verdade registrada por construção.

## Como renderizar

```bash
# livro navegável (HTML + PDF)
quarto render
quarto render --to pdf      # XeLaTeX
quarto render --to typst    # alternativa rápida

# documento único autocontido
quarto render tutorial-completo.qmd --to html
```

## Artefatos produzidos

| Arquivo | O que é |
|---|---|
| `_book/index.html` | livro navegável completo |
| `tutorial-completo.html` | **documento único autocontido** (offline) |
| `_book/agriPlantStress-tutorial.pdf` | PDF único (XeLaTeX) |
| `RELATORIO-AO-AUTOR.md` | achados com severidade, causa e teste de regressão |
| `ANEXO-A-tecnica.qmd` | nota técnica de achados para o leitor |

## Estrutura

```
tutorial/
  _quarto.yml                  configuração do livro e dos formatos
  _common.R                    biblioteca, formatação, cache, registro de uso
  _data/simular_discrepantes.R gerador dos 15 cenários discrepantes
  _artefatos/                  cache, inventário da API, registros de uso/decisão
  index.qmd                    apresentação, mapa da API, tabela de cenários
  01-fundamentos.qmd ... 14-classes-s3.qmd
  99-cobertura-auditoria.qmd   cobertura calculada da API
  ANEXO-A-tecnica.qmd          nota técnica de achados
  tutorial-completo.qmd        wrapper do documento único
```

## Os 15 cenários discrepantes

Cada cenário parte dos dados sintéticos reais do pacote e injeta discrepâncias,
registrando **quais linhas** foram corrompidas e **de que forma**. Isso permite
perguntar se o procedimento automático recuperou a verdade.

| S | Bloco | Discrepância plantada |
|---|---|---|
| 01 | fundamentos | duplicata, NA, Inf/NaN, divisor zero, valor negativo, chave não única |
| 02 | clorofila | índice negativo e fora de escala |
| 03 | PAM | Fo > Fm, Fm' ausente, Fm < Fo |
| 04 | OJIP | tempo não crescente, tempo duplicado, ruído, F300 ausente |
| 05 | IRGA | A negativo, g_s = 0, Ci > Ca, VPD extremo, A-Ci não-monótona |
| 06 | água | RWC > 100, ψ com sinal trocado, fresh < dry |
| 07 | térmico/RGB | Tdry < Twet, radiometria ausente |
| 08 | nutrição | zero, concentração negativa, unidade mg/kg como % |
| 09 | DRIS | população de referência pequena e degenerada |
| 10 | CND | zero estrutural, parte negativa, closure impossível |
| 11 | espectros | reflectância negativa e > 1, buraco e irregularidade |
| 12 | wavelet | comprimento não potência de 2, NaN, sinal constante |
| 13 | fusão | chave duplicada, tempo desalinhado |
| 14 | ML | separação perfeita, desbalanceamento, vazamento forçado |
| 15 | conformal | deslocamento de domínio e cobertura sob teste |

## Contrato editorial

1. Nenhum comportamento é descrito antes de ser executado.
2. **Nenhum número é digitado na prosa**: tudo vem de interpolação.
3. A cobertura da API é **calculada**, não afirmada.
4. Toda afirmação sobre procedimento exige repetição.
5. Todo capítulo fecha com uma decisão e a evidência numérica que a sustenta.

## Reproducibilidade

Apague `_artefatos/cache-*.rds` para forçar o recálculo. O cache é indexado por
assinatura do código que o gerou, então um bloco alterado invalida a entrada
correspondente automaticamente.

O pacote foi executado a partir da biblioteca local em
`../../04_lib` (com backends opcionais) e de `D:/RLibrary`.
