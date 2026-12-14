# Android Device Inspector

Diagnóstico **somente leitura** de aparelhos Android via ADB, em PowerShell. Sem root.

## Requisitos
- Windows 10/11
- Platform-Tools: `winget install Google.PlatformTools`
- Depuração USB ativada

## Uso
```powershell
powershell -ExecutionPolicy Bypass -File .\inspector.ps1
```
O relatório JSON é salvo em `reports\`, sem o número de série.

## Teste sem aparelho
```powershell
powershell -ExecutionPolicy Bypass -File .\tests\test.ps1
```

## Limitações
Os valores são os declarados pelo sistema e não comprovam integridade.
Há perfis de referência apenas para SM-G781B e SM-G780G.

## Próximos passos
- [x] Testado no SM-G781B (Android 13)
- [ ] Relatório HTML
- [ ] Comparar duas coletas

