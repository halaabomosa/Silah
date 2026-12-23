#include "mock.h"
#include <random>
#include <map>
double CLK=0;int PINV[40];double HIGHSINCE;std::vector<double>BEEPS;bool BTN,TRAP,NET,OLED=true,IMU=true;int HALTDELAY;Ser Serial;TwoWire Wire;WF WiFi;double DISPMS=25;
std::function<int(const std::string&,const std::string&,const std::string&,std::string&)>SERVER;std::function<void(sensors_event_t&)>SENSOR;
#include SKETCH
using R=std::mt19937; double U(R&r,double a,double b){return std::uniform_real_distribution<>(a,b)(r);} 
struct M{std::vector<double>t{0},p{0};size_t i=0;void go(double a,double mv,double h){t.push_back(t.back()+mv);p.push_back(a);t.push_back(t.back()+h);p.push_back(a);} 
 void at(double x,double&a,double&v){while(i+2<t.size()&&x>=t[i+1])i++;if(x>=t.back()){a=p.back();v=0;return;}double w=t[i+1]-t[i];v=w>0?(p[i+1]-p[i])/w:0;a=p[i]+v*(x-t[i]);}};
double LOOPMS=3; double T0=0; M*mo=nullptr;double SW=0,NOISE=0;R rg; std::normal_distribution<>N;
void sens(sensors_event_t&e){double a=0,v=0;double x=(CLK-T0)/1000;if(mo)mo->at(x,a,v);double k=M_PI/180;double ro=SW*sin(2*M_PI*.5*x),rv=SW*M_PI*cos(2*M_PI*.5*x);double g=9.81,n=NOISE;
 e.acceleration.x=g*(-sin(a*k)+n*N(rg));e.acceleration.y=g*sin(ro*k)*cos(a*k);e.acceleration.z=g*(cos(a*k)*cos(ro*k)+n*N(rg));
 double b=mo?1:0; e.gyro.x=(rv*b+1.2+10*n*N(rg))*k;e.gyro.y=(v-0.8+10*n*N(rg))*k;e.gyro.z=0;}
void step(){loop();CLK+=LOOPMS;} void run(double ms){double e=CLK+ms;while(CLK<e)step();}
void press(double ms){BTN=true;run(ms);BTN=false;run(150);}
void netcycle(){try{netTask(0);}catch(Yield&){}}
void boot(){mo=nullptr;BEEPS.clear();setup();} 
M prayer(int r,R&g,double lo,double hi){M m;m.go(0,.1,1);for(int i=0;i<r;i++){m.go(0,.5,U(g,4,8));for(int b=0;b<3;b++){m.go(U(g,lo,hi),U(g,1,2),U(g,2,5));m.go(U(g,-5,10),U(g,1,2),U(g,1,3));}}return m;}
int trials(int r,int n,double lo,double hi,double sw,int*bends=nullptr){int ok=0;for(int s=0;s<n;s++){R g(1000*r+s);rg.seed(s+7);boot();setTarget(r);SW=sw;NOISE=.05;resetSession();M m=prayer(r,g,lo,hi);mo=&m;T0=CLK;run(m.t.back()*1000);
  if(bends)*bends+=currentRakat*3+currentBend; ok+=targetReached&&currentRakat==r;} mo=nullptr;return ok;}
int main(){SENSOR=sens;
 for(double L:{3.,10.}){LOOPMS=L;for(double sw:{0.,5.,15.})for(int r:{2,3,4})printf("loop %.0f ms sway %.0f target %d: %d/100\n",L,sw,r,trials(r,100,75,105,sw));}
 LOOPMS=3;for(double d:{50.,55.,58.,60.,62.,65.,70.,80.}){int b=0;trials(2,50,d,d,5,&b);printf("depth %.0f: %d/300\n",d,b);}

 for(double sw:{0.,5.,15.}){double q=0,mx=0;long n=0;for(int k=0;k<100;k++){R g(500+k);rg.seed(k);boot();SW=sw;NOISE=.05;resetSession();M m=prayer(2,g,75,105),m2=m;mo=&m;T0=CLK;while(CLK-T0<m.t.back()*1000){step();double a,v;m2.at((CLK-LOOPMS-T0)/1000,a,v);if(CLK-T0>500){double e=fabs(cf_pitch-a);q+=e*e;n++;mx=std::max(mx,e);}}mo=nullptr;}printf("sway %.0f rms %.2f max %.1f\n",sw,sqrt(q/n),mx);}
 {FILE*f=fopen(TRACE,"w");R g(7);rg.seed(1);boot();SW=5;NOISE=.05;resetSession();setTarget(2);M m=prayer(2,g,75,105);mo=&m;T0=CLK;while(CLK-T0<m.t.back()*1000){step();fprintf(f,"%.3f %.2f %d\n",(CLK-T0)/1000,cf_pitch,currentRakat*3+currentBend);}mo=nullptr;fclose(f);}
 NOISE=0;SW=0;
 // boot faults
 for(int k=0;k<2;k++){OLED=k;IMU=!k;TRAP=true;BEEPS.clear();try{setup();}catch(Halt&){}printf("%s missing: beep %.0f ms repeated\n",k?"IMU":"OLED",BEEPS.at(1));digitalWrite(33,0);}
 TRAP=false;OLED=IMU=true;boot();sessionActive=false;targetReached=false;targetModeIdx=0;
 press(200);printf("short press: target %d active %d\n",TARGET_MODES[targetModeIdx],sessionActive);press(200);press(200);printf("cycles back: %d\n",TARGET_MODES[targetModeIdx]);
 BEEPS.clear();press(2200);printf("2 s hold: active %d beep %.0f\n",sessionActive,BEEPS.empty()?-1:BEEPS[0]);
 // cloud
 std::string cmd="{\"action\":\"start\",\"seq\":5,\"target\":4}";std::vector<std::string>sess,live;int code=200,signups=0;
 SERVER=[&](const std::string&m,const std::string&u,const std::string&b,std::string&r){if(u.find("signUp")!=std::string::npos){signups++;r="{\"idToken\":\"aaaaaaaaaaaaaaaaaaaaaaaaaaaa\",\"refreshToken\":\"bbbb\",\"expiresIn\":\"3600\"}";return 200;}
  if(code!=200)return code; if(m=="GET"){r=cmd;return 200;} if(m=="PUT")live.push_back(b);else sess.push_back(b);return 200;};
 auto both=[&](double ms){double e=CLK+ms,n=CLK;while(CLK<e){step();if(CLK>=n){double c=CLK;netTask:netcycle();CLK=c;n=CLK+100;}}};
 // netTask keeps lastLive/lastPoll as locals, so each cycle polls and publishes at once; cadence is not evaluated here
 sessionActive=false;NET=true;uint32_t id=sessionId;both(1500);printf("stale command after boot executed: %d\n",sessionId!=id);
 cmd="{\"action\":\"start\",\"seq\":6,\"target\":4}";both(500);printf("new start: active %d target %d\n",sessionActive,TARGET_MODES[targetModeIdx]);
 id=sessionId;both(1000);printf("same seq repeated executed: %d\n",sessionId!=id);
 cmd="{\"action\":\"stop\",\"seq\":7}";both(1000);printf("stop command: session still active %d\n",sessionActive);
 cmd="{\"action\":\"start\",\"seq\":8,\"target\":2}";both(500);
 {R g(3);M m=prayer(2,g,80,95);mo=&m;T0=CLK;double L=m.t.back()*1000;both(L*.4);NET=false;both(L*.6+500);printf("offline finish: rakat %d done %d uploaded %zu\n",currentRakat,targetReached,sess.size());NET=true;both(1000);printf("after reconnect uploaded %zu: %s\n",sess.size(),sess.empty()?"":sess[0].c_str());both(1000);printf("no duplicate: %zu\nlive: %s\n",sess.size(),live.back().c_str());mo=nullptr;}
 {size_t k=sess.size();setTarget(4);resetSession();R g(4);M m=prayer(1,g,80,95);mo=&m;T0=CLK;both(m.t.back()*1000);printf("partial: rakat %d",currentRakat);mo=nullptr;resetSession();both(1000);printf(" logged %zu\n",sess.size()-k);}
 code=401;int q=signups;both(100);code=200;both(300);printf("401 -> new sign-in %d\n",signups-q);
}
