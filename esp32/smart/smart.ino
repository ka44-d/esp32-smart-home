// Smart Home ESP32 - خفيف: نفس الشغل كله، تحكم تطبيق + تحكم محلي
#include <Wire.h>
#include <WiFi.h>
#include <WebServer.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>

const char *SSID = "YOUR_WIFI_NAME", *PASS = "YOUR_WIFI_PASSWORD";
const char *API_KEY = "CHANGE_ME_LOCAL_API_KEY";
const char *DB = "https://YOUR_PROJECT-default-rtdb.REGION.firebasedatabase.app";
enum { P_SDA=21, P_SCL=22, TRIG=25, ECHO=33, FLAME=32, GAS=34, SERVO=13,
       FAN=26, LED=27, BUZZ=23, LEDF=19, LEDG=18 };

byte lcdA = 0;
WebServer web(80);
bool flameLow=1, fire=0, gas=0, fanOn=0, fanApp=0, ledOn=0, door=0, buzz=0, gasSeen=0;
bool pFire=0, pGas=0, pDoor=0, pFan=0, pLed=0;
int dist=999, pos=0, fireCnt=0, gasCnt=0, nearCnt=0, doorCm=15, fanHold=5, pend=-1;
unsigned long tLoop=0, tDisp=0, tFb=0, tWifi=0, tGas=0, tNear=0, tPut=0, tHist=0;
String last;

void setFan(bool o){ fanOn=o; digitalWrite(FAN, o?LOW:HIGH); }
void setLed(bool o){ ledOn=o; digitalWrite(LED, o?HIGH:LOW); }

void nib(byte n, bool rs){
  byte v=(n<<4)|8|(rs?1:0);
  Wire.beginTransmission(lcdA); Wire.write(v|4); Wire.endTransmission();
  delayMicroseconds(50);
  Wire.beginTransmission(lcdA); Wire.write(v); Wire.endTransmission();
  delayMicroseconds(50);
}
void lcdB(byte v, bool rs){ nib(v>>4,rs); nib(v&15,rs); }
void lcdInit(){
  Wire.begin(P_SDA,P_SCL);
  for(byte a:{0x27,0x3F}){ Wire.beginTransmission(a);
    if(!Wire.endTransmission()){ lcdA=a; break; } }
  if(!lcdA) return;
  delay(50); nib(3,0); delay(5); nib(3,0); delay(1); nib(3,0); nib(2,0);
  lcdB(0x28,0); lcdB(0x0C,0); lcdB(0x06,0); lcdB(0x01,0); delay(2);
}
void lcd2(const char*a,const char*b){
  if(!lcdA) return;
  char x[17],y[17]; snprintf(x,17,"%-16s",a); snprintf(y,17,"%-16s",b);
  lcdB(0x80,0); for(char c:String(x)) lcdB(c,1);
  lcdB(0xC0,0); for(char c:String(y)) lcdB(c,1);
}
void pulse(int ang){
  int us=500+ang*1900/180;
  digitalWrite(SERVO,HIGH); delayMicroseconds(us);
  digitalWrite(SERVO,LOW); delay(20-us/1000);
}
void moveDoor(bool open){
  if(open==door) return; door=open;
  int t=open?90:0;
  while(pos!=t){ pos+=(pos<t)?min(3,t-pos):-min(3,pos-t); pulse(pos); }
  for(int i=0;i<15;i++) pulse(pos);
}
int readDist(){
  digitalWrite(TRIG,LOW); delayMicroseconds(2);
  digitalWrite(TRIG,HIGH); delayMicroseconds(10);
  digitalWrite(TRIG,LOW);
  long d=pulseIn(ECHO,HIGH,25000);
  int cm=d?d/58.3:999;
  return (cm<2||cm>400)?999:cm;
}
String statusJson(){
  char b[200];
  snprintf(b,200,"{\"led\":%s,\"lamp\":%s,\"fan\":%s,\"fire\":%s,\"gas\":%s,\"door\":%s,\"distance\":%d}",
    ledOn?"true":"false",ledOn?"true":"false",fanOn?"true":"false",
    fire?"true":"false",gas?"true":"false",door?"true":"false",dist>=900?-1:dist);
  return b;
}
int jsonInt(const String&s,const char*k,int f){
  int i=s.indexOf(String("\"")+k+"\":");
  return i<0?f:s.substring(i+strlen(k)+3).toInt();
}
void post(WiFiClientSecure&c,HTTPClient&h,const char*p,const char*body){
  if(h.begin(c,String(DB)+p)){
    h.addHeader("Content-Type","application/json"); h.POST(body); h.end();
  }
}
void firebase(){
  if(WiFi.status()!=WL_CONNECTED) return;
  WiFiClientSecure c; c.setInsecure();
  HTTPClient h; h.setTimeout(2000);
  if(h.begin(c,String(DB)+"/smartHome/controls.json")){
    if(h.GET()==200){
      String s=h.getString();
      if(s.indexOf("\"led\":true")>=0) setLed(1);
      else if(s.indexOf("\"led\":false")>=0) setLed(0);
      if(s.indexOf("\"fan\":true")>=0) fanApp=1;
      else if(s.indexOf("\"fan\":false")>=0) fanApp=0;
      doorCm=constrain(jsonInt(s,"doorCm",doorCm),5,50);
      fanHold=constrain(jsonInt(s,"fanHoldSec",fanHold),0,60);
    }
    h.end();
  }
  char p[300];
  snprintf(p,300,"{\"online\":true,\"fire\":%s,\"gas\":%s,\"distance\":%d,\"doorOpen\":%s,\"led\":%s,\"fan\":%s,\"buzzer\":%s}",
    fire?"true":"false",gas?"true":"false",dist>=900?-1:dist,
    door?"true":"false",ledOn?"true":"false",fanOn?"true":"false",buzz?"true":"false");
  if(last!=p||millis()-tPut>=5000){
    if(h.begin(c,String(DB)+"/smartHome/state.json")){
      h.addHeader("Content-Type","application/json");
      if(h.PUT(p)==200){ last=p; tPut=millis(); }
      h.end();
    }
  }
  if(millis()-tHist>=10000){
    tHist=millis(); char hp[340];
    snprintf(hp,340,"{\"fire\":%s,\"gas\":%s,\"distance\":%d,\"doorOpen\":%s,\"led\":%s,\"fan\":%s,\"buzzer\":%s,\"ts\":{\".sv\":\"timestamp\"}}",
      fire?"true":"false",gas?"true":"false",dist>=900?-1:dist,
      door?"true":"false",ledOn?"true":"false",fanOn?"true":"false",buzz?"true":"false");
    post(c,h,"/smartHome/history.json",hp);
  }
  struct{const char*n;bool now,*prev;} ev[]={
    {"fire",fire,&pFire},{"gas",gas,&pGas},{"door",door,&pDoor},
    {"fan",fanOn,&pFan},{"led",ledOn,&pLed}};
  for(auto&e:ev) if(e.now!=*e.prev){
    *e.prev=e.now; char ep[140];
    snprintf(ep,140,"{\"type\":\"%s\",\"value\":%s,\"ts\":{\".sv\":\"timestamp\"}}",
      e.n,e.now?"true":"false");
    post(c,h,"/smartHome/events.json",ep);
  }
  if(pend>=0){
    char cp[160];
    snprintf(cp,160,"{\"device\":\"led\",\"value\":%s,\"source\":\"local\",\"ts\":{\".sv\":\"timestamp\"}}",
      pend?"true":"false");
    post(c,h,"/smartHome/commands.json",cp); pend=-1;
  }
}
void setup(){
  pinMode(FAN,OUTPUT); pinMode(LED,OUTPUT); pinMode(BUZZ,OUTPUT);
  pinMode(LEDF,OUTPUT); pinMode(LEDG,OUTPUT); pinMode(TRIG,OUTPUT);
  pinMode(ECHO,INPUT); pinMode(FLAME,INPUT); pinMode(GAS,INPUT);
  pinMode(SERVO,OUTPUT); setFan(0); setLed(0);
  for(int i=0;i<15;i++) pulse(0);
  lcdInit(); lcd2("Smart Home","Starting...");
  lcd2("Flame calibrate","No flame please");
  int hi=0;
  for(int i=0;i<40;i++){ hi+=digitalRead(FLAME)==HIGH; delay(30); }
  flameLow=hi>20;
  lcd2("Self test","LEDs+Buzzer+LED");
  digitalWrite(LEDF,HIGH); digitalWrite(LEDG,HIGH);
  digitalWrite(BUZZ,HIGH); setLed(1); delay(400);
  digitalWrite(BUZZ,LOW); delay(300);
  digitalWrite(LEDF,LOW); digitalWrite(LEDG,LOW); setLed(0);
  lcd2("Self test","Fan 1 sec"); setFan(1); delay(1000); setFan(0);
  lcd2("Self test","Door"); moveDoor(1); delay(600); moveDoor(0);
  WiFi.mode(WIFI_STA); WiFi.begin(SSID,PASS);
  lcd2("WiFi...",SSID);
  unsigned long t0=millis();
  while(WiFi.status()!=WL_CONNECTED&&millis()-t0<15000) delay(250);
  if(WiFi.status()==WL_CONNECTED){
    lcd2("WiFi OK",WiFi.localIP().toString().c_str()); delay(2000);
  } else { lcd2("WiFi FAILED","offline"); delay(1000); }
  web.on("/",[]{
    web.send(200,"text/html",
      "<meta name=viewport content='width=device-width'><h2>LED</h2>"
      "<button onclick=\"fetch('/led?state=on&key="+String(API_KEY)+"')\">ON</button> "
      "<button onclick=\"fetch('/led?state=off&key="+String(API_KEY)+"')\">OFF</button>");
  });
  auto ledH=[]{
    if(web.arg("key")!=API_KEY) return web.send(401,"application/json","{\"error\":\"bad key\"}");
    if(web.arg("state")=="on"){ setLed(1); pend=1; }
    else if(web.arg("state")=="off"){ setLed(0); pend=0; }
    else return web.send(400,"application/json","{\"error\":\"state\"}");
    web.send(200,"application/json",statusJson());
  };
  web.on("/led",ledH); web.on("/lamp",ledH);
  web.on("/status",[]{ web.send(200,"application/json",statusJson()); });
  web.begin();
}
void loop(){
  web.handleClient();
  unsigned long now=millis();
  if(WiFi.status()!=WL_CONNECTED&&now-tWifi>=10000){ tWifi=now; WiFi.reconnect(); }
  if(now-tLoop>=100){
    tLoop=now;
    fireCnt=(digitalRead(FLAME)==(flameLow?LOW:HIGH))?min(fireCnt+1,10):0;
    fire=fireCnt>=3;
    if(now<20000){ gasCnt=0; gas=0; }
    else{ gasCnt=(digitalRead(GAS)==LOW)?min(gasCnt+1,10):0; gas=gasCnt>=3; }
    if(gas){ tGas=now; gasSeen=1; }
    bool want=gas||fanApp||(gasSeen&&now-tGas<(unsigned long)fanHold*1000);
    if(want!=fanOn) setFan(want);
    dist=readDist();
    bool near=dist<(door?doorCm+5:doorCm);
    nearCnt=near?min(nearCnt+1,5):0;
    if(!door&&nearCnt>=2){ moveDoor(1); tNear=millis(); }
    else if(door){
      if(near) tNear=now;
      else if(now-tNear>=3000) moveDoor(0);
    }
  }
  if(now-tFb>=1000){ tFb=now; firebase(); }
  now=millis();
  digitalWrite(LEDF,fire); digitalWrite(LEDG,gas);
  buzz=fire?(now/150)%2==0:gas&&(now/500)%2==0;
  digitalWrite(BUZZ,buzz);
  if(now-tDisp>=500){
    tDisp=now; char a[24],b[24],d[8];
    if(dist>=900) snprintf(d,8,"---"); else snprintf(d,8,"%d",dist);
    snprintf(a,24,"Fire:%-3s Gas:%-3s",fire?"YES":"no",
      now<20000?"wrm":gas?"YES":"no");
    snprintf(b,24,"D:%-3scm Dr:%-5s",d,door?"OPEN":"SHUT");
    lcd2(a,b);
  }
}