#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <math.h>
#define WIFI_SSID     "NAMA_WIFI_ANDA"
#define WIFI_PASSWORD "PASSWORD_WIFI_ANDA"
#define SENSOR_IR 4
#define BUZZER    16
#define LCD_SDA 21
#define LCD_SCL 22
#define SENSOR_ACTIVE LOW
WiFiClientSecure secureClient;
LiquidCrystal_I2C lcd(0x27, 16, 2);
const char* FIREBASE_URL = "https://monitoring-bandul-default-rtdb.asia-southeast1.firebasedatabase.app";
const float G_TEORI = 9.81;
const int JUMLAH_VARIASI = 3;
const int JUMLAH_PERULANGAN = 5;
const int JUMLAH_DATA = 10;
const float panjangTali[3] ={
0.15, 0.30, 0.45}
;
const int sudutSimpangan[3] ={
30, 60, 90}
;
float dataPeriode[JUMLAH_DATA];
float rataRata = 0;
float jumlahWaktu = 0;
float standarDeviasi = 0;
float gravitasiEksperimen = 0;
float errorPersen = 0;
float akurasiPersen = 0;
float presisiPersen = 0;
float rsdPersen = 0;
int lastRawState = HIGH;
int stableState = HIGH;
unsigned long lastDebounceTime = 0;
const unsigned long DEBOUNCE_MS = 30;
unsigned long buzzerOffTime = 0;
bool buzzerActive = false;
void tampilkanSiap(int variasi, int perulangan){
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("ALAT SIAP");
lcd.setCursor(0, 1);
lcd.print("DI GUNAKAN V");
lcd.print(variasi + 1);
lcd.print(" P");
lcd.print(perulangan + 1);
}
void tampilkanDeteksi(int jumlahSampel){
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("BANDUL");
lcd.setCursor(0, 1);
lcd.print("TERDETEKSI ");
lcd.print(jumlahSampel);
lcd.print("/10");
}
void tampilkanSelesai(){
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("PENGUKURAN");
lcd.setCursor(0, 1);
lcd.print("SELESAI - KIRIM");
}
void connectWiFi(){
if (WiFi.status() == WL_CONNECTED){
return;
}
Serial.println();
Serial.println("Menghubungkan WiFi...");
WiFi.mode(WIFI_STA);
WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
while (WiFi.status() != WL_CONNECTED){
delay(500);
Serial.print(".");
}
Serial.println();
Serial.println("WiFi berhasil terhubung!");
Serial.print("IP Address: ");
Serial.println(WiFi.localIP());
}
void bunyiBuzzer(){
digitalWrite(BUZZER, HIGH);
buzzerActive = true;
buzzerOffTime = millis() + 40;
}
void updateBuzzer(){
if (buzzerActive && millis() >= buzzerOffTime){
digitalWrite(BUZZER, LOW);
buzzerActive = false;
}
}
float faktorKoreksi(int sudut){
const float PI_VALUE = 3.14159265359;
float theta = sudut * PI_VALUE / 180.0;
float k = sin(theta / 2.0);
float a = 1.0;
float b = sqrt(1.0 - k * k);
for (int i = 0; i < 20; i++){
float nextA = (a + b) / 2.0;
float nextB = sqrt(a * b);
a = nextA;
b = nextB;
if (fabs(a - b) < 0.0000001){
break;
}
}
return 1.0 / a;
}
void hitungStatistik(int variasi){
jumlahWaktu = 0;
for (int i = 0; i < JUMLAH_DATA; i++){
jumlahWaktu += dataPeriode[i];
}
rataRata = jumlahWaktu / JUMLAH_DATA;
float totalKuadrat = 0;
for (int i = 0; i < JUMLAH_DATA; i++){
float selisih = dataPeriode[i] - rataRata;
totalKuadrat += selisih * selisih;
}
standarDeviasi = sqrt(totalKuadrat / (JUMLAH_DATA - 1));
float koreksi = faktorKoreksi(sudutSimpangan[variasi]);
const float PI_VALUE = 3.14159265359;
gravitasiEksperimen = (4.0 * PI_VALUE * PI_VALUE * panjangTali[variasi] * koreksi * koreksi) / (rataRata * rataRata);
errorPersen = fabs(gravitasiEksperimen - G_TEORI) / G_TEORI * 100.0;
akurasiPersen = 100.0 - errorPersen;
rsdPersen = (standarDeviasi / rataRata) * 100.0;
presisiPersen = 100.0 - rsdPersen;
}
void tampilkanHasil(int variasi, int perulangan){
Serial.println();
Serial.println("======================================");
Serial.println("       HASIL PENGUKURAN BANDUL");
Serial.println("======================================");
Serial.print("Panjang Tali : ");
Serial.print(panjangTali[variasi] * 100);
Serial.println(" cm");
Serial.print("Sudut        : ");
Serial.print(sudutSimpangan[variasi]);
Serial.println(" derajat");
Serial.print("Perulangan   : ");
Serial.println(perulangan + 1);
Serial.println("--------------------------------------");
Serial.println("DATA PERIODE:");
for (int i = 0; i < JUMLAH_DATA; i++){
Serial.print(i + 1);
Serial.print(". ");
Serial.print(dataPeriode[i], 4);
Serial.println(" s");
}
Serial.println("--------------------------------------");
Serial.print("Jumlah Waktu       : ");
Serial.println(jumlahWaktu, 4);
Serial.print("Rata-rata Periode  : ");
Serial.println(rataRata, 4);
Serial.print("Standar Deviasi    : ");
Serial.println(standarDeviasi, 6);
Serial.print("Gravitasi Eks      : ");
Serial.println(gravitasiEksperimen, 4);
Serial.print("Error (%)          : ");
Serial.println(errorPersen, 4);
Serial.print("Akurasi (%)        : ");
Serial.println(akurasiPersen, 4);
Serial.print("RSD (%)            : ");
Serial.println(rsdPersen, 4);
Serial.print("Presisi (%)        : ");
Serial.println(presisiPersen, 4);
Serial.println("======================================");
}
void ukurPeriode(int variasi, int perulangan){
int jumlahDeteksi = 0;
int jumlahSampel = 0;
unsigned long waktuLintasanSama = 0;
bool baselineAda = false;
lastRawState = digitalRead(SENSOR_IR);
stableState = lastRawState;
lastDebounceTime = millis();
Serial.println();
Serial.println("Menunggu gerakan bandul...");
Serial.println("Mengumpulkan 10 periode.");
tampilkanSiap(variasi, perulangan);
while (jumlahSampel < JUMLAH_DATA){
updateBuzzer();
int raw = digitalRead(SENSOR_IR);
if (raw != lastRawState){
lastDebounceTime = millis();
lastRawState = raw;
}
if (millis() - lastDebounceTime >= DEBOUNCE_MS && raw != stableState){
stableState = raw;
if (stableState == SENSOR_ACTIVE){
unsigned long sekarang = millis();
jumlahDeteksi++;
bunyiBuzzer();
tampilkanDeteksi(jumlahSampel);
if (jumlahDeteksi % 2 == 1){
if (!baselineAda){
waktuLintasanSama = sekarang;
baselineAda = true;
} else{
unsigned long delta = sekarang - waktuLintasanSama;
waktuLintasanSama = sekarang;
float T = delta / 1000.0;
if (T > 0.1 && T < 20.0){
dataPeriode[jumlahSampel] = T;
jumlahSampel++;
tampilkanDeteksi(jumlahSampel);
Serial.print("Data ke-");
Serial.print(jumlahSampel);
Serial.print(" : ");
Serial.print(T, 4);
Serial.println(" sekon");
}
}
}
}
}
if (WiFi.status() != WL_CONNECTED){
connectWiFi();
}
delay(1);
}
Serial.println();
Serial.println("10 DATA BERHASIL DIKUMPULKAN!");
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("10 DATA SELESAI");
lcd.setCursor(0, 1);
lcd.print("PENGUKURAN OK");
hitungStatistik(variasi);
tampilkanHasil(variasi, perulangan);
}
String buatJSON(int variasi, int perulangan){
String json = "{";
json += "\"panjang_cm\":";
json += String(panjangTali[variasi] * 100, 0);
json += ",";
json += "\"sudut_derajat\":";
json += String(sudutSimpangan[variasi]);
json += ",";
json += "\"perulangan\":";
json += String(perulangan + 1);
json += ",";
json += "\"gravitasi_teori\":";
json += String(G_TEORI, 4);
json += ",";
json += "\"periode_s\":[";
for (int i = 0; i < JUMLAH_DATA; i++){
if (i > 0) json += ",";
json += String(dataPeriode[i], 4);
}
json += "],";
json += "\"jumlah_waktu_s\":";
json += String(jumlahWaktu, 4);
json += ",";
json += "\"rata_rata_periode_s\":";
json += String(rataRata, 4);
json += ",";
json += "\"standar_deviasi_s\":";
json += String(standarDeviasi, 6);
json += ",";
json += "\"gravitasi_eksperimen\":";
json += String(gravitasiEksperimen, 4);
json += ",";
json += "\"error_persen\":";
json += String(errorPersen, 4);
json += ",";
json += "\"akurasi_persen\":";
json += String(akurasiPersen, 4);
json += ",";
json += "\"rsd_persen\":";
json += String(rsdPersen, 4);
json += ",";
json += "\"presisi_persen\":";
json += String(presisiPersen, 4);
json += ",";
json += "\"jumlah_data\":10";
json += "}";
return json;
}
bool kirimFirebase(int variasi, int perulangan){
connectWiFi();
String namaVariasi;
if (variasi == 0){
namaVariasi = "variasi_15cm_30derajat";
} else if (variasi == 1){
namaVariasi = "variasi_30cm_60derajat";
} else{
namaVariasi = "variasi_45cm_90derajat";
}
String path = "/hasil_penelitian/" + namaVariasi + "/perulangan_" + String(perulangan + 1) + ".json";
String url = String(FIREBASE_URL) + path;
String jsonData = buatJSON(variasi, perulangan);
HTTPClient http;
http.begin(secureClient, url);
http.addHeader( "Content-Type", "application/json");
http.setTimeout(20000);
Serial.println();
Serial.println("Mengirim hasil ke Firebase...");
tampilkanSelesai();
int httpCode = http.PUT(jsonData);
bool berhasil = (httpCode == HTTP_CODE_OK);
Serial.print("HTTP Response: ");
Serial.println(httpCode);
if (berhasil){
Serial.println("UPLOAD FIREBASE BERHASIL!");
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("DATA TERSIMPAN");
lcd.setCursor(0, 1);
lcd.print("Firebase sukses");
Serial.print("Lokasi data: ");
Serial.println(path);
} else{
Serial.println("UPLOAD FIREBASE GAGAL!");
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("UPLOAD GAGAL");
lcd.setCursor(0, 1);
lcd.print("Cek koneksi WiFi");
Serial.println(http.errorToString(httpCode));
Serial.println(http.getString());
}
http.end();
return berhasil;
}
void setup(){
Serial.begin(115200);
Serial.setTimeout(1000);
Wire.begin(LCD_SDA, LCD_SCL);
lcd.init();
lcd.backlight();
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("SISTEM BANDUL");
lcd.setCursor(0, 1);
lcd.print("Inisialisasi...");
pinMode(SENSOR_IR, INPUT);
pinMode(BUZZER, OUTPUT);
digitalWrite(BUZZER, LOW);
secureClient.setInsecure();
Serial.println();
Serial.println("======================================");
Serial.println("   SISTEM PENGUJIAN BANDUL SEDERHANA");
Serial.println("       WEMOS D1 R32 + FC-51");
Serial.println("======================================");
connectWiFi();
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("ALAT SIAP");
lcd.setCursor(0, 1);
lcd.print("WiFi terhubung");
delay(1500);
Serial.println();
Serial.println("KONFIGURASI PENELITIAN:");
Serial.println("Variasi 1: 15 cm - 30 derajat");
Serial.println("Variasi 2: 30 cm - 60 derajat");
Serial.println("Variasi 3: 45 cm - 90 derajat");
Serial.println();
Serial.println("5 perulangan setiap variasi.");
Serial.println("10 periode setiap perulangan.");
Serial.println("TOTAL DATA: 150 PERIODE");
}
void loop(){
for (int v = 0; v < JUMLAH_VARIASI; v++){
Serial.println();
Serial.println("######################################");
Serial.print("MEMULAI VARIASI KE-");
Serial.println(v + 1);
Serial.print("Panjang tali: ");
Serial.print(panjangTali[v] * 100);
Serial.println(" cm");
Serial.print("Sudut: ");
Serial.print(sudutSimpangan[v]);
Serial.println(" derajat");
Serial.println("######################################");
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("ATUR BANDUL V");
lcd.print(v + 1);
lcd.setCursor(0, 1);
lcd.print(panjangTali[v] * 100, 0);
lcd.print("cm ");
lcd.print(sudutSimpangan[v]);
lcd.print(" derajat");
Serial.println("Pengukuran dimulai otomatis dalam 5 detik...");
delay(5000);
for (int r = 0; r < JUMLAH_PERULANGAN; r++){
Serial.println();
Serial.println("======================================");
Serial.print("PERULANGAN KE-");
Serial.println(r + 1);
Serial.println("======================================");
ukurPeriode(v, r);
bool uploadBerhasil = kirimFirebase(v, r);
while (!uploadBerhasil){
Serial.println();
Serial.println("UPLOAD GAGAL.");
Serial.println("Periksa WiFi dan Firebase.");
Serial.println("Ketik ULANG untuk mencoba upload lagi.");
while (true){
updateBuzzer();
if (Serial.available()){
String input = Serial.readStringUntil('\n');
input.trim();
input.toUpperCase();
if (input == "ULANG"){
break;
}
}
delay(5);
}
uploadBerhasil = kirimFirebase(v, r);
}
Serial.println();
Serial.println("PERULANGAN BERHASIL DISIMPAN!");
}
Serial.println();
Serial.print("VARIASI KE-");
Serial.print(v + 1);
Serial.println(" SELESAI!");
}
Serial.println();
Serial.println("======================================");
Serial.println("SELURUH PENGUJIAN SELESAI!");
Serial.println("150 DATA BERHASIL DIPROSES.");
Serial.println("PERIKSA FIREBASE REALTIME DATABASE.");
Serial.println("======================================");
lcd.clear();
lcd.setCursor(0, 0);
lcd.print("SEMUA DATA");
lcd.setCursor(0, 1);
lcd.print("SELESAI - CEK DB");
while (true){
updateBuzzer();
delay(100);
}
}
