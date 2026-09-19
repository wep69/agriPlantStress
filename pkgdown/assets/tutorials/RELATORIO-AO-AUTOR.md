# Relatório ao autor — achados de auditoria da API `agriPlantStress` 1.0.0

**Autor do relatório:** sessão de auditoria por execução do tutorial completo
**Data:** 2026-09-19
**Pacote auditado:** `agriPlantStress` 1.0.0
**Ambiente:** R 4.6.0 (2026-04-24 ucrt), `x86_64-w64-mingw32/x64`, Windows 11
**Método:** sondagem exaustiva por execução, com verdade plantada em dados
sintéticos discrepantes (skill `api-audited-tutorial`)

Este documento é escrito para quem vai **mexer no código**. Cada achado traz
severidade, passos de reprodução, causa provável, correção sugerida e teste de
regressão. Os achados verificados como comportamento correto aparecem na seção
final, para não gerar trabalho desnecessário.

---

## Resumo executivo

| # | Função(ões) | Severidade | Estado | Impacto |
|---|---|---|---|---|
| 1 | `aps_qc()` | Alta | Novo | Caminhos documentados (`data.frame`, `AgriPlantData`) abortam |
| 2 | `aps_wave_ojip()`, `aps_wave_time()` | **Crítica** | Novo | Duas funções estáveis nunca funcionam |
| 3 | QC de clorofila (CFL2060) | Baixa | Escopo | Sem teto de escala simétrico ao CFL1030 |
| 4 | `aps_pam()` vs `aps_qp()/aps_ql()` | Baixa | Contrato | Construtor aceita objeto que a análise não usa |
| 5 | QC de IRGA | Baixa | Escopo | Sem regra para ponto-zero degenerado em `A`/`g_s` |

**Recomendação:** corrigir os achados 1 e 2 antes de qualquer release 1.0.x; os
achados 3 a 5 são decisões de escopo documentáveis.

---

## Achado 1 — `aps_qc()` falha nos caminhos `data.frame` e `AgriPlantData`

**Severidade:** Alta. Bloqueia o uso mais simples da função.

### Reprodução mínima

```r
library(agriPlantStress)
d <- data.frame(plant_id = c("P1", "P2", "P3"), SPAD = c(41, 38, NA))
aps_qc(d)              # Erro: argumento tem comprimento zero
aps_qc(aps_data(d))    # Erro: argumento tem comprimento zero
```

### Causa provável

Em `R/instruments.R`, a checagem de perfil não tem guarda para `NULL`:

```r
if (profile %in% c("falker_clorofilog_cfl1030", "falker_clorofilog_cfl2060")) {
```

Para `data.frame` e `AgriPlantData`, `profile` permanece `NULL`.
`NULL %in% c(...)` devolve `logical(0)`, e `if (logical(0))` aborta. A checagem
adjacente de `generic_spad` usa `identical()`, que é seguro por acaso, mas
ficaria mais robusta com a mesma guarda.

### Correção sugerida

```r
if (!is.null(profile) &&
    profile %in% c("falker_clorofilog_cfl1030", "falker_clorofilog_cfl2060")) {
  ...
}
```

### Teste de regressão

```r
test_that("aps_qc aceita os tres tipos documentados", {
  d <- data.frame(plant_id = c("P1", "P2"), SPAD = c(41, 38))
  expect_s3_class(aps_qc(d), "aps_qc")
  expect_s3_class(aps_qc(aps_data(d)), "aps_qc")
  m <- aps_measurement(d, aps_instrument("chlorophyll_meter"),
                       aps_protocol(aps_instrument("chlorophyll_meter"), "P1"))
  expect_s3_class(aps_qc(m), "aps_qc")
})
```

---

## Achado 2 — `aps_wave_ojip()` e `aps_wave_time()` nunca constroem o objeto

**Severidade:** Crítica. Duas funções exportadas, estáveis, não funcionam.

### Reprodução mínima

```r
library(agriPlantStress)
d <- data.frame(t = 1:64, v = rnorm(64))
aps_wave_time(d, value = "v", time = "t")

o <- aps_demo_data("ojip")
oj <- aps_ojip(o, time = "time_us", fluorescence = "fluorescence_a.u.",
               id = "sample_id", treatment = "treatment", time_unit = "us")
aps_wave_ojip(oj, signal = "fluorescence_a.u.", group = "sample_id", time = "time_us")
```

Ambas falham com:

```
Erro: <agriPlantStress::AgriWaveletFeatures> object is invalid:
- @features must be a data.frame
```

### Causa provável

Em `R/wavelet-features.R`, a montagem da linha usa `c()` sobre dois quadros:

```r
out[[k]] <- c(data.frame(group = nm, stringsAsFactors = FALSE),
              as.data.frame(as.list(r)))
```

`c()` sobre `data.frame` devolve uma **lista**, não um quadro. Em seguida,
`do.call(rbind, out)` sobre uma lista de listas devolve uma **matriz**, e o
validador S7 exige `@features` como `data.frame`.

Confirmação da mecânica:

```r
class(c(data.frame(a = 1), data.frame(b = 2)))       # "list"
is.data.frame(c(data.frame(a = 1), data.frame(b = 2)))  # FALSE
```

### Correção sugerida

```r
# em aps_wave_ojip()
out[[i]] <- cbind(data.frame(trace_id = ids[i], stringsAsFactors = FALSE),
                  as.data.frame(as.list(r)))

# em aps_wave_time()
out[[k]] <- cbind(data.frame(group = nm, stringsAsFactors = FALSE),
                  as.data.frame(as.list(r)))
```

ou, mais direto: `data.frame(group = nm, as.list(r))`.

### Contraste que confirma o diagnóstico

`aps_wave_spectrum()` (que usa `cbind(x@sample_data, ft)`) e
`aps_wave_image()` (que usa `as.data.frame(as.list(vals))`) **funcionam**.
Apenas as duas rotas que usam `c()` falham.

### Teste de regressão

```r
test_that("aps_wave_time e aps_wave_ojip constroem AgriWaveletFeatures", {
  d <- data.frame(t = 1:64, v = rnorm(64))
  expect_s7_class(aps_wave_time(d, value = "v", time = "t"), AgriWaveletFeatures)
  o <- aps_demo_data("ojip")
  oj <- aps_ojip(o, time = "time_us", fluorescence = "fluorescence_a.u.",
                 id = "sample_id", treatment = "treatment", time_unit = "us")
  expect_s7_class(
    aps_wave_ojip(oj, signal = "fluorescence.a.u.", group = "sample_id",
                  time = "time_us"),
    AgriWaveletFeatures)
})
```

> Observação: o tutorial não pôde demonstrar as rotas de wavelet de séries
> temporais por causa deste defeito. Enquanto ele persistir, a linha
> correspondente permanece em zero na auditoria de cobertura, e fecha sozinha
> quando a correção entrar.

---

## Achado 3 — QC de clorofila sem teto de escala para o CFL2060

**Severidade:** Baixa (escopo).

`aps_clorofilog(model = "CFL2060")` aceita `ICF_total = 137`. A regra
`cfl1030_icf_outside_documented_scale` existe apenas para o CFL1030. Se o
CFL2060 tem teto físico documentado, a regra simétrica reduziria a chance de
índice impossível passar pela triagem.

**Correção sugerida:** generalizar a regra existente para incluir o CFL2060, com
o teto do fabricante como parâmetro.

---

## Achado 4 — `aps_pam()` aceita objeto que `aps_qp()`/`aps_ql()` não usam

**Severidade:** Baixa (contrato de dados).

```r
p <- aps_demo_data("pam")[, setdiff(names(aps_demo_data("pam")), "Fop")]
pm <- aps_pam(p)          # aceita
aps_qp(pm)                # Erro: PAM column Fop is required.
```

**Correção sugerida:** ou avisar na construção quando `Fop` estiver ausente, ou
documentar explicitamente que `qP`/`qL` exigem `Fo'` e que a coluna pode ser
adicionada depois.

---

## Achado 5 — QC de IRGA sem regra para ponto-zero degenerado

**Severidade:** Baixa (escopo, assimetria entre camadas).

`aps_wue()` protege a divisão ($g_s = 0 \Rightarrow \text{iWUE} = NA$), mas
`aps_irga_qc()` não possui regra para divisores zero nem para valores de $A$
abaixo de um plausível. O dado problemático passa pela triagem sem marcação.

**Correção sugerida:** acrescentar regras `gs_zero` e `A_implausible_null`
(ex.: $|A| < 0{,}1$ com $g_s = 0$), reservando a decisão científica ao usuário.

---

## Verificações sem achado (não geram trabalho)

| Comportamento | Resultado observado |
|---|---|
| `aps_etr()` sem `absorptance` e `psii_fraction` | recusa explicativa, sem valor universal |
| `aps_pressure_chamber()` com sinal positivo | aviso explicativo |
| `aps_rwc()` com fresh > turgid e fresh < dry | aviso explicativo |
| `aps_cwsi()` com Tdry ≤ Twet | NA + aviso |
| `aps_cnd_composition()` com parte negativa | recusa explicativa |
| `aps_cnd_composition()` com zero no default | recusa explicativa |
| `aps_compare_compositions()` vs `compositions` | desvio 1.8e-15 |
| `aps_dris_norms()` com referência pequena | recusa explicativa |
| `aps_leakage_check()` | calcula sobreposição de grupo |
| `aps_conformal_predict()` com conjunto vazio | tabela com `set_size = 0` |
| `aps_wave_spectrum()` com NaN | recusa explicativa |

---

## Prioridade sugerida

1. **Achado 2** (crítico, correção de uma linha por função).
2. **Achado 1** (alto, correção de uma linha).
3. Achados 3–5 (escopo, documentáveis).

Uma release 1.0.1 com os achados 1 e 2 corrigidos e os testes de regressão
acima resolve o essencial sem quebrar o contrato congelado da 1.0.0: nenhuma
mudança de assinatura, apenas correção de comportamento defeituoso.
