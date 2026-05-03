# 🌱 Estufa Inteligente — Monitoramento IoT com ESP32 + MQTT + Node-RED

> Trabalho Prático — Monitoramento Inteligente com IoT  
> Curso: Análise e Desenvolvimento de Sistemas — FIAP Paulista

---

## 📋 Descrição do Projeto

Sistema de monitoramento em tempo real de uma **estufa agrícola** utilizando tecnologias de IoT. O sistema coleta dados dos sensores de temperatura/umidade do ar (DHT22) e umidade do solo, transmite via protocolo MQTT, processa no Node-RED, armazena no MySQL e exibe em um dashboard interativo — tudo integrado a dados climáticos externos via API do OpenWeather.

---

## 🏗️ Arquitetura da Solução

```
┌─────────────────────────────────────────────────────────────────┐
│                       ESTUFA (Hardware)                         │
│                                                                 │
│  ┌──────────┐   ┌──────────────┐   ┌───────────────────────┐   │
│  │  DHT22   │   │  Sensor Solo │   │       ESP32           │   │
│  │ Temp/Umid│──▶│  (Analógico) │──▶│  WiFi + MQTT Client   │   │
│  └──────────┘   └──────────────┘   └──────────┬────────────┘   │
└────────────────────────────────────────────────│────────────────┘
                                                 │ MQTT / WiFi
                                                 ▼
                                    ┌────────────────────────┐
                                    │   broker.hivemq.com    │
                                    │   (Broker MQTT Público)│
                                    └────────────┬───────────┘
                                                 │
                         ┌───────────────────────┘
                         │ Subscribe: estufa/clima
                         │            estufa/solo
                         ▼
              ┌──────────────────────┐         ┌──────────────────┐
              │       Node-RED       │◀────────│  OpenWeather API │
              │  ┌────────────────┐  │  HTTP   │  (Clima Externo) │
              │  │  Processamento │  │  GET    └──────────────────┘
              │  │  + Alertas     │  │
              │  └───────┬────────┘  │
              └──────────│───────────┘
                    ┌────┴────┐
                    │         │
                    ▼         ▼
             ┌──────────┐ ┌──────────────────┐
             │  MySQL   │ │  Dashboard       │
             │ estufa_db│ │  Node-RED UI     │
             │ (histórico│ │  Gauges, Gráficos│
             │  leituras)│ │  Alertas, API    │
             └──────────┘ └──────────────────┘
```

**Fluxo de dados:**
1. ESP32 lê os sensores a cada **5 segundos**
2. Publica JSONs nos tópicos MQTT `estufa/clima` e `estufa/solo`
3. Node-RED recebe, processa e dispara alertas condicionais
4. A cada **10 minutos**, busca clima externo na OpenWeather API
5. Dados persistidos no MySQL e exibidos no dashboard em tempo real

---

## 🛠️ Tecnologias Utilizadas

| Camada | Tecnologia | Versão / Observação |
|---|---|---|
| **Microcontrolador** | ESP32 DevKit v1 | Dual-core 240 MHz |
| **Sensor** | DHT22 | Temperatura + Umidade do Ar |
| **Sensor** | Sensor Capacitivo de Solo | Analógico (GPIO 34) |
| **Protocolo IoT** | MQTT | Publish/Subscribe |
| **Broker** | HiveMQ Público | `broker.hivemq.com:1883` |
| **Processamento** | Node-RED | v3.x + node-red-dashboard |
| **Banco de Dados** | MySQL | v8.x |
| **API Externa** | OpenWeather | Free tier (1.000 req/dia) |
| **Linguagem ESP32** | C++ (Arduino Framework) | Arduino IDE 2.x |

---

## ⚡ Instruções de Execução

### Pré-requisitos

- Arduino IDE 2.x com suporte ao ESP32
- Node.js 18+ e Node-RED instalados
- MySQL Server rodando localmente
- Conta gratuita na [OpenWeather API](https://openweathermap.org/api)

---

### 1️⃣ Configurar o ESP32

#### Instalar bibliotecas na Arduino IDE

Vá em **Sketch → Include Library → Manage Libraries** e instale:

| Biblioteca | Autor |
|---|---|
| `DHT sensor library` | Adafruit |
| `Adafruit Unified Sensor` | Adafruit |
| `PubSubClient` | Nick O'Leary |
| `ArduinoJson` | Benoit Blanchon |

#### Configurar credenciais

Abra `esp32_estufa.ino` e edite as linhas:

```cpp
const char* WIFI_SSID     = "SEU_SSID";    // ← nome da sua rede Wi-Fi
const char* WIFI_PASSWORD = "SUA_SENHA";   // ← senha da sua rede
```

#### Montagem do circuito

| Componente | Pino ESP32 |
|---|---|
| DHT22 — Data | GPIO 4 |
| DHT22 — VCC | 3.3V |
| DHT22 — GND | GND |
| Sensor Solo — OUT | GPIO 34 (ADC) |
| Sensor Solo — VCC | 3.3V |
| Sensor Solo — GND | GND |

> 💡 **Dica:** O GPIO 34 do ESP32 é somente entrada analógica — perfeito para o sensor de solo.

#### Upload

Selecione a placa `ESP32 Dev Module`, a porta COM correta e clique em **Upload**. Monitore o Serial (115200 baud) para verificar a conexão.

---

### 2️⃣ Criar o Banco de Dados MySQL

```bash
# Execute no terminal (substitua 'root' pelo seu usuário MySQL)
mysql -u root -p < banco_estufa.sql
```

Ou abra o arquivo `banco_estufa.sql` no MySQL Workbench e execute.

---

### 3️⃣ Configurar o Node-RED

#### Instalação (caso não tenha)

```bash
npm install -g --unsafe-perm node-red
```

#### Instalar paletas necessárias

```bash
# Navegue até o diretório do Node-RED
cd ~/.node-red

# Dashboard UI
npm install node-red-dashboard

# Node MySQL
npm install node-red-node-mysql
```

#### Importar o fluxo

1. Inicie o Node-RED: `node-red`
2. Acesse `http://localhost:1880`
3. Clique no menu ☰ → **Import**
4. Cole o conteúdo do arquivo `nodered_flow.json`
5. Clique em **Import**

#### Configurar credenciais no fluxo

- **MySQL:** Clique 2x no nó `💾 MySQL estufa_db` → insira `host`, `porta`, `usuário` e `senha`
- **OpenWeather:** Clique 2x no nó `🔗 Monta URL OpenWeather` → substitua `SUA_CHAVE_OPENWEATHER` pela sua API Key

#### Fazer Deploy

Clique no botão vermelho **Deploy** no canto superior direito.

---

### 4️⃣ Acessar o Dashboard

```
http://localhost:1880/ui
```

O dashboard exibirá:
- Gauges de temperatura, umidade do ar e umidade do solo
- Gráficos de linha históricos
- Dados do clima externo via OpenWeather
- Alertas em tempo real (toasts)

---

## 📁 Estrutura do Repositório

```
estufa-iot-fiap/
├── esp32/
│   └── esp32_estufa.ino          # Código do microcontrolador
├── nodered/
│   └── nodered_flow.json         # Fluxo Node-RED (importar direto)
├── banco/
│   └── banco_estufa.sql          # DDL MySQL (cria banco + tabelas)
├── docs/
│   └── arquitetura.png           # Diagrama da arquitetura (opcional)
└── README.md                     # Este arquivo
```

---

## 🎯 Critérios Atendidos

| Critério | Status |
|---|---|
| Comunicação MQTT com tópicos organizados | ✅ |
| Mínimo 2 sensores (DHT22 + Solo) | ✅ |
| Leitura periódica (5 s) | ✅ |
| Node-RED recebe, processa e exibe | ✅ |
| Dashboard com gauges e gráficos | ✅ |
| Persistência em MySQL | ✅ |
| Integração com API Externa (OpenWeather) | ✅ |
| Alertas condicionais | ✅ |
| Documentação no GitHub | ✅ |

---

## 👨‍💻 Autores

- Guilherme Sola Garcia — RM 563674  
- Clayton Alves dos Santos — RM 562285  
- Turma: ADS — FIAP Paulista  
- Ano: 2025

---

## Link Video do YouTube
https://youtu.be/LderJ7LZZ-g?si=zUztcr6B5um-TYAq

## 📄 Licença

Projeto acadêmico — FIAP ADS. Uso educacional.
