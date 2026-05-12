# Setup Guide – Oracle EBS WebADI Mass AP Priority Update

## Prerequisites

- Oracle EBS R12 with Payables module
- System Administrator or Application Developer responsibility
- Access to deploy database objects (VIEW, PACKAGE)
- Access to configure WebADI integrators (BNE setup)
- Internet Explorer with ActiveX enabled (required for WebADI Excel download)

---

## Step 1 – Create the Lookup

Create the lookup type in Oracle EBS:

- **Lookup Type:** `ABRL_AP_WEBADI_INFORMACOES`
- **Meaning:** ABRL - AP - Planilha WebAdi - Limita Informações
- **Application:** Payables (200)

Add lookup values for excluded priorities (tag = `EXCLUIR`, description = `PRIORIDADE`):
```
Codes: 14, 20, 24, 31, 32, 51, 54, 69, 87, 95, 97, 12
```

Add lookup values for excluded payment groups (tag = `EXCLUIR`, description = `GRUPO_PAGAMENTO`):
```
GPS, IMPOSTO, RH FOLHA, FORNECEDOR INTERNACIONAL
```

---

## Step 2 – Deploy Database Objects

Run in order:

```sql
-- 1. Create the view
@sql/XXAP_ABERTO_WEBADI_VW.sql

-- 2. Compile the package spec
@XXAP_WEBADI_PRIORIDADE_PKS.pls

-- 3. Compile the package body
@XXAP_WEBADI_PRIORIDADE_PKB.pls
```

Verify:
```sql
SELECT object_name, object_type, status
  FROM user_objects
 WHERE object_name LIKE 'XXAP%'
ORDER BY object_type, object_name;
```

---

## Step 3 – Load LDT Files

Use FNDLOAD to load the WebADI integrator, menu function, and lookup:

```bash
# Load lookup values
FNDLOAD apps/pwd 0 Y UPLOAD $FND_TOP/patch/115/import/afffload.lct LKP_ABRL_AP_WEBADI_INF.ldt

# Load WebADI integrator
FNDLOAD apps/pwd 0 Y UPLOAD $BNE_TOP/patch/115/import/bneintegrator.lct FNC_XXAP_PRI.ldt

# Load menu
FNDLOAD apps/pwd 0 Y UPLOAD $FND_TOP/patch/115/import/afffload.lct MNU_ABRL_AP_CUSTOMIZACOES.ldt
```

---

## Step 4 – Configure Internet Explorer for WebADI

WebADI requires specific IE security zone settings:

1. Open IE → Tools → Internet Options → Security → Trusted Sites
2. Add the Oracle EBS URL to Trusted Sites
3. Set security level to allow ActiveX controls
4. Enable: "Initialize and script ActiveX controls not marked as safe"

> ⚠️ Note: IE security settings may be reset by corporate IT policy updates. Coordinate with the IT team to maintain the configuration.

---

## Step 5 – Assign Menu Function to Responsibility

1. In System Administrator, go to Security → Responsibility → Define
2. Find or create the AP responsibility
3. Add `ABRL_AP_CUSTOMIZACOES` to the menu

---

## Step 6 – Test

1. Log into EBS with the AP responsibility
2. Navigate to the WebADI function (ABRL - AP - Customizações)
3. Select integrator: **ABRL - AP - Alteração de Prioridade de Títulos em Aberto**
4. Select a filter (e.g., ABRIL COM - FORNECEDOR NACIONAL - ÚLTIMOS 30 DIAS)
5. Verify that Excel downloads with open installments
6. Edit one `PRIORIDADE` value
7. Upload back and confirm the change in `AP_PAYMENT_SCHEDULES_ALL`

---

## Troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| Excel doesn't open | ActiveX not enabled in IE | Review IE Trusted Sites settings |
| No data in spreadsheet | Filter returns 0 rows | Check view filters and lookup exclusions |
| Upload fails silently | Package error | Check `XXAP_WEBADI_PRIORIDADE_PKB` for exceptions |
| Lookup values not filtering | Wrong language code | Ensure `language = 'PTB'` matches your EBS language |
| Function not visible | Menu not assigned | Assign `ABRL_AP_CUSTOMIZACOES` to the responsibility |
