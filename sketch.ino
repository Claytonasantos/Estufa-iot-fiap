#include <WiFi.h>
#include <PubSubClient.h>
#include <DHT.h>
#include <ArduinoJson.h>

const char* WIFI_SSID     = "Wokwi-GUEST";
const char* WIFI_PASSWORD = "";

const char* MQTT_SERVER = "broker.hivemq.com";
const int   MQTT_PORT     = 1883;
const char* MQTT_CLIENT_ID = "esp32-estufa-fiap";

const char* TOPICO_CLIMA = "estufa/clima";
const char* TOPICO_SOLO  = "estufa/solo";

#define PINO_DHT    4
#define TIPO_DHT    DHT22
#define PINO_SOLO   34

const unsigned long INTERVALO_MS = 5000;

DHT dht(PINO_DHT, TIPO_DHT);
WiFiClient wifiClient;
PubSubClient mqttClient(wifiClient);
unsigned long ultimaLeitura = 0;

void conectarWifi() {
  Serial.print("[WiFi] Conectando a ");
  Serial.print(WIFI_SSID);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();
  Serial.print("[WiFi] Conectado! IP: ");
  Serial.println(WiFi.localIP());
}

void conectarMQTT() {
  while (!mqttClient.connected()) {
    Serial.print("[MQTT] Conectando ao broker...");
    if (mqttClient.connect(MQTT_CLIENT_ID)) {
      Serial.println(" OK!");
    } else {
      Serial.print(" Falhou (rc=");
      Serial.print(mqttClient.state());
      Serial.println("). Tentando em 5s...");
      delay(5000);
    }
  }
}

void publicarClima() {
  float temperatura = dht.readTemperature();
  float umidade_ar  = dht.readHumidity();
  if (isnan(temperatura) || isnan(umidade_ar)) {
    Serial.println("[DHT22] Falha na leitura.");
    return;
  }
  StaticJsonDocument<128> doc;
  doc["temperatura"] = round(temperatura * 10.0) / 10.0;
  doc["umidade_ar"]  = round(umidade_ar  * 10.0) / 10.0;
  char payload[128];
  serializeJson(doc, payload);
  mqttClient.publish(TOPICO_CLIMA, payload);
  Serial.print("[MQTT → estufa/clima] ");
  Serial.println(payload);
}

void publicarSolo() {
  int leituraRaw   = analogRead(PINO_SOLO);
  const int ADC_SECO    = 3800;
  const int ADC_MOLHADO = 1200;
  int umidade_solo = map(leituraRaw, ADC_SECO, ADC_MOLHADO, 0, 100);
  umidade_solo = constrain(umidade_solo, 0, 100);
  StaticJsonDocument<64> doc;
  doc["umidade_solo"] = umidade_solo;
  doc["raw"]          = leituraRaw;
  char payload[64];
  serializeJson(doc, payload);
  mqttClient.publish(TOPICO_SOLO, payload);
  Serial.print("[MQTT → estufa/solo] ");
  Serial.println(payload);
}

void setup() {
  Serial.begin(115200);
  Serial.println("\n=== Estufa Inteligente - FIAP ===");
  dht.begin();
  conectarWifi();
  mqttClient.setServer(MQTT_SERVER, MQTT_PORT);
  mqttClient.setBufferSize(512);
  conectarMQTT();
}

void loop() {
  if (!mqttClient.connected()) conectarMQTT();
  mqttClient.loop();
  unsigned long agora = millis();
  if (agora - ultimaLeitura >= INTERVALO_MS) {
    ultimaLeitura = agora;
    publicarClima();
    publicarSolo();
  }
}