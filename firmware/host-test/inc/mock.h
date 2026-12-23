#pragma once
#include <string>
#include <cstring>
#include <cstdio>
#include <cstdint>
#include <cmath>
#include <vector>
#include <functional>
extern double CLK; // ms
inline unsigned long millis(){return (unsigned long)CLK;}
struct Halt{};
extern int PINV[40]; extern double HIGHSINCE; extern std::vector<double> BEEPS; extern bool BTN; extern int HALTDELAY;
#define HIGH 1
#define LOW 0
#define OUTPUT 1
#define INPUT_PULLUP 2
inline void pinMode(int,int){}
inline int digitalRead(int){return BTN?LOW:HIGH;}
inline void digitalWrite(int p,int v){ if(v&&!PINV[p])HIGHSINCE=CLK; if(!v&&PINV[p])BEEPS.push_back(CLK-HIGHSINCE); PINV[p]=v;}
extern bool TRAP;
inline void delay(int d){CLK+=d; if(TRAP&&BEEPS.size()>=5)throw Halt();}
struct String:std::string{ using std::string::string; String(){} String(const std::string&s):std::string(s){} 
 int indexOf(const String&k,int f=0)const{auto r=find(k,f);return r==npos?-1:(int)r;} int indexOf(char c,int f=0)const{auto r=find(c,f);return r==npos?-1:(int)r;}
 String substring(int a,int b)const{return String(substr(a,b-a));} long toInt()const{return atol(c_str());}};
inline String operator+(const String&a,const String&b){return String((const std::string&)a+(const std::string&)b);}
inline String operator+(const String&a,const char*b){return String((const std::string&)a+b);}
inline String operator+(const char*a,const String&b){return String(a+(const std::string&)b);}
struct Ser{void begin(int){} template<class T>void print(T){} template<class T>void println(T){}}; extern Ser Serial;
struct TwoWire{void begin(int,int){}}; extern TwoWire Wire;
#define WL_CONNECTED 3
#define WIFI_STA 1
extern bool NET;
struct WF{void mode(int){}void setAutoReconnect(bool){}void begin(const char*,const char*){}int status(){return NET?3:0;}}; extern WF WiFi;
struct WiFiClientSecure{void setInsecure(){}};
extern std::function<int(const std::string&,const std::string&,const std::string&,std::string&)> SERVER;
struct HTTPClient{std::string u,r;bool begin(WiFiClientSecure&,const String&s){u=s;return true;}void addHeader(const char*,const char*){}void setTimeout(int){}void setReuse(bool){}
 int go(const char*m,const std::string&b){if(!NET)return -1;return SERVER(m,u,b,r);} int GET(){return go("GET","");}int POST(const String&b){return go("POST",b);}int PUT(const String&b){return go("PUT",b);} String getString(){return String(r);}void end(){}};
#define SSD1306_WHITE 1
#define SSD1306_SWITCHCAPVCC 2
extern bool OLED,IMU; extern double DISPMS;
struct Adafruit_SSD1306{Adafruit_SSD1306(int,int,TwoWire*,int){}bool begin(int,int){return OLED;}void clearDisplay(){}void setTextSize(int){}void setTextColor(int){}void setCursor(int,int){}template<class T>void print(T){}void fillCircle(int,int,int,int){}void display(){CLK+=DISPMS;}};
struct sensors_event_t{struct{float x,y,z;}acceleration,gyro;};
#define MPU6050_RANGE_2_G 0
#define MPU6050_RANGE_250_DEG 0
#define MPU6050_BAND_10_HZ 0
extern std::function<void(sensors_event_t&)> SENSOR;
struct Adafruit_MPU6050{bool begin(){return IMU;}void setAccelerometerRange(int){}void setGyroRange(int){}void setFilterBandwidth(int){}void getEvent(sensors_event_t*a,sensors_event_t*g,sensors_event_t*){sensors_event_t e;SENSOR(e);a->acceleration=e.acceleration;g->gyro=e.gyro;}};
#define pdMS_TO_TICKS(x) (x)
struct Yield{}; inline void vTaskDelay(int){throw Yield();}
inline void xTaskCreatePinnedToCore(void(*)(void*),const char*,int,void*,int,void*,int){}
