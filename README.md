# Script de Recuperação SFTP Cisco PPM

Este script baixa arquivos ZIP de um servidor SFTP do Cisco PPM para um repositório local, verificando quais arquivos já existem para evitar downloads desnecessários.

## Funcionalidades

- ✅ Baixa apenas arquivos que faltam (evita duplicação)
- ✅ Suporte a qualquer arquivo `.zip` (não apenas CSV)
- ✅ Parâmetros configuráveis via linha de comando
- ✅ Logs detalhados de todas as operações
- ✅ Verificação de arquivos já processados (`.zip` e `.gz`)
- ✅ Tratamento de erros robusto

## Uso Básico

```bash
# Usar valores padrão
./recover_cisco_ppm_sftp.sh

# Apenas mudar a data
./recover_cisco_ppm_sftp.sh --date 20251015

# Ver todas as opções
./recover_cisco_ppm_sftp.sh --help
```

## Parâmetros Disponíveis

| Parâmetro | Descrição | Padrão |
|-----------|-----------|---------|
| `--host` | Host do servidor SFTP | `10.175.245.12` |
| `--port` | Porta do servidor SFTP | `22` |
| `--user` | Usuário SFTP | `altaiaPPM` |
| `--pass` | Senha SFTP | `temp_pass` |
| `--remote-dir` | Diretório remoto no servidor | `PPM/csv/export15min` |
| `--date` | Data a recuperar (YYYYMMDD) | `20251010` |
| `--local-dir` | Diretório base local | `/opt/ptin/medrepo/...` |
| `--help` | Exibe ajuda | - |

## Exemplos de Uso

### Recuperar dados de uma data específica
```bash
./recover_cisco_ppm_sftp.sh --date 20251015
```

### Usar servidor diferente
```bash
./recover_cisco_ppm_sftp.sh --host 192.168.1.100 --port 2222 --user meu_usuario --pass minha_senha
```

### Mudar diretórios
```bash
./recover_cisco_ppm_sftp.sh --remote-dir "PPM/dados/export" --local-dir "/var/dados/cisco"
```

### Configuração completa
```bash
./recover_cisco_ppm_sftp.sh \
  --host 10.175.245.12 \
  --port 22 \
  --user altaiaPPM \
  --pass temp_pass \
  --remote-dir "PPM/csv/export15min" \
  --date 20251010 \
  --local-dir "/opt/ptin/medrepo/staging/synchronizedRepository/CISCO/MPLS/127.0.0.1"
```

## Como Funciona

1. **Conecta** ao servidor SFTP usando as credenciais fornecidas
2. **Lista** todos os arquivos `.zip` no diretório remoto da data especificada
3. **Verifica** quais arquivos já existem localmente (`.zip` ou `.gz`)
4. **Baixa** apenas os arquivos que estão em falta
5. **Registra** todas as operações em log

## Estrutura de Diretórios

```
/opt/ptin/medrepo/staging/synchronizedRepository/CISCO/MPLS/127.0.0.1/
└── 20251010/                    # Data (YYYYMMDD)
    ├── arquivo1.csv.zip
    ├── arquivo2.csv.zip
    └── ...
```

## Logs

Os logs são salvos em: `/home/namf/recovery/cisco_ppm_recovery_YYYYMMDD.log`

Exemplo de log:
```
==== 2025-01-10 14:30:15 | Início SFTP Cisco PPM 20251010 ====
Remotos: 5 | Em falta: 2
TMP: /tmp/cisco_ppm_ABC123
Movendo para /opt/ptin/medrepo/...
Conteúdo em /opt/ptin/medrepo/...: 3 ficheiros
==== 2025-01-10 14:30:45 | Fim SFTP Cisco PPM 20251010 ====
```

## Pré-requisitos

- **lftp** instalado no sistema
- Permissões de escrita no diretório de destino
- Acesso de rede ao servidor SFTP
- Diretório de destino deve existir

## Instalação do lftp

```bash
# Ubuntu/Debian
sudo apt-get install lftp

# CentOS/RHEL
sudo yum install lftp

# macOS
brew install lftp
```

## Tratamento de Erros

O script para imediatamente se:
- O diretório de destino não existir
- O comando `lftp` não estiver instalado
- Houver erro de conexão SFTP
- Parâmetros inválidos forem fornecidos

## Segurança

- Senhas são passadas via parâmetro (considere usar variáveis de ambiente em produção)
- Arquivos baixados recebem permissões 664
- Diretórios recebem permissões 775
- Logs contêm informações sensíveis (credenciais)

## Troubleshooting

### Erro: "lftp não instalado"
```bash
# Instale o lftp conforme instruções acima
```

### Erro: "pasta destino não existe"
```bash
# Crie o diretório antes de executar
mkdir -p /caminho/para/destino
```

### Erro: "Aviso: nenhum *.zip do dia"
- Verifique se a data está correta
- Confirme se existem arquivos no diretório remoto
- Teste a conexão SFTP manualmente

### Logs não aparecem
```bash
# Verifique se o diretório de logs existe
mkdir -p /home/namf/recovery
```
