// Two local Win32 notification icons. No service. Optional palette in adjacent INI files.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <shellapi.h>
#include <objbase.h>
#include <stdint.h>
#include <stdio.h>
#include <algorithm>
#pragma comment(lib,"user32.lib")
#pragma comment(lib,"gdi32.lib")
#pragma comment(lib,"shell32.lib")
#pragma comment(lib,"ole32.lib")
#pragma comment(linker,"/manifestdependency:\"type='win32' name='Microsoft.Windows.Common-Controls' version='6.0.0.0' processorArchitecture='*' publicKeyToken='6595b64144ccf1df' language='*'\"")
namespace {
constexpr wchar_t cls[]=L"Tray.CPU.RAM.Native.v1";
constexpr UINT callback=WM_APP+28, period=3000;
UINT recreated=0;
HWND window=nullptr;
bool added[2]={}, menuOpen=false;
int last[2]={-1,-1};
wchar_t previousTip[2][128]{};
DWORD lastColor[2]{};
uint64_t prevTotal=0,prevIdle=0;
const GUID ids[2]={
 {0x74240cb0,0x7758,0x47c3,{0xb7,0x82,0x40,0x4a,0xac,0xca,0xef,0x2a}},
 {0xeed6aa72,0xc3d3,0x4418,{0xb0,0xaf,0x0e,0xbe,0x25,0xf5,0x4f,0x9b}}
};
struct Pair {const wchar_t* name;DWORD text[2];};
constexpr Pair palette[]={
 {L"Жемчуг и лаванда",{0xF5F2FB,0xCBB8FF}},
 {L"Молочный и лайм",{0xF3F4EC,0xC3EB84}},
 {L"Шампань и медь",{0xFFEACD,0xFFAB86}},
 {L"Мята и сирень",{0x8DE4CC,0xC6B3FF}},
 {L"Лёд и розовый кварц",{0xA8D8F4,0xF2BACA}},
 {L"Белый",{0xF5F5F5,0xF5F5F5}}
};
constexpr int choices=sizeof palette/sizeof palette[0];
int scheme=choices;
DWORD accent[2]={0xFFEACD,0xFDA5BA};
ULONGLONG checked=0;
wchar_t fileName[MAX_PATH]{},syncFile[MAX_PATH]{};
struct Pressure {
 int stage=0,candidate=0,streak=0;
 void add(int v,int warn,int crit){
  int next=v>=crit?2:v>=warn?1:0;
  if(stage==2 && v>=crit-4)next=2;
  if(stage==1 && v>=warn-4 && next<1)next=1;
  if(next==stage){streak=0;candidate=stage;return;}
  if(next!=candidate){candidate=next;streak=1;}else ++streak;
  if(streak>=3){stage=next;streak=0;}
 }
} pressure[2];
int cpuLog[10]{},filled=0,cursor=0;
DWORD currentColor(int i){
 if(pressure[i].stage==2)return 0xFF757C;
 if(pressure[i].stage==1)return 0xFFBD66;
 return scheme==choices?accent[i]:palette[scheme].text[i];
}
void readChoice(){
 if(!GetModuleFileNameW(nullptr,fileName,MAX_PATH)||wcslen(fileName)>=MAX_PATH-30)return;
 auto slash=wcsrchr(fileName,L'\\');if(!slash)return;
 *++slash=0;wcscpy_s(syncFile,fileName);wcscat_s(syncFile,L"Afterglow.ini");wcscat_s(fileName,L"Palette.ini");
 scheme=GetPrivateProfileIntW(L"Colors",L"Choice",choices,fileName);
 if(scheme<0||scheme>choices)scheme=choices;
}
void readAccent(){
 if(scheme!=choices||!*syncFile)return;
 auto now=GetTickCount64();
 if(checked && now-checked<12000)return;
 checked=now;
 for(int k=0;k<2;k++){
  wchar_t hex[12]{};
  if(GetPrivateProfileStringW(L"Afterglow",k?L"RAM":L"CPU",L"",hex,12,syncFile)==6){
   wchar_t* end=nullptr;DWORD value=wcstoul(hex,&end,16);
   if(end==hex+6&&value!=accent[k]){accent[k]=value;last[k]=-1;}
  }
 }
}
int sizeIcon(){
 auto n=GetSystemMetricsForDpi(SM_CXSMICON,GetDpiForSystem());
 return std::clamp(n,16,96);
}
HBITMAP plane(int w,int h,DWORD** raw){
 BITMAPINFO b{};auto& m=b.bmiHeader;m.biSize=sizeof m;m.biWidth=w;m.biHeight=-h;
 m.biPlanes=1;m.biBitCount=32;m.biCompression=BI_RGB;
 return CreateDIBSection(nullptr,&b,DIB_RGB_COLORS,(void**)raw,nullptr,0);
}
HICON paint(int index,int value){
 const int size=sizeIcon(),s=4,dim=size*s,wide=dim*2;
 DWORD *src=nullptr,*dst=nullptr;
 auto hd=CreateCompatibleDC(nullptr);
 auto srcmap=plane(wide,dim,&src),bitmap=plane(size,size,&dst);
 HFONT face=CreateFontW(-MulDiv(dim,85,100),0,0,0,600,FALSE,FALSE,FALSE,DEFAULT_CHARSET,OUT_TT_PRECIS,CLIP_DEFAULT_PRECIS,ANTIALIASED_QUALITY,DEFAULT_PITCH,L"Segoe UI");
 HICON icon=nullptr;
 if(hd&&face&&bitmap&&srcmap&&src&&dst){
  auto prev=SelectObject(hd,srcmap),prevFont=SelectObject(hd,face);
  SetTextColor(hd,RGB(255,255,255));SetBkColor(hd,0);
  wchar_t text[8];swprintf_s(text,L"%d",value);
  int length=(int)wcslen(text);
  ZeroMemory(src,wide*dim*sizeof(DWORD));
  RECT r={0,0,wide,dim};
  DrawTextW(hd,text,length,&r,DT_CENTER|DT_VCENTER|DT_SINGLELINE|DT_NOPREFIX);
  GdiFlush();
  int left=wide,top=dim,right=-1,bottom=-1;
  for(int y=0;y<dim;y++)for(int x=0;x<wide;x++)if(src[y*wide+x]&255){
   left=std::min(x,left);right=std::max(x,right);top=std::min(y,top);bottom=std::max(y,bottom);
  }
  int drawn=right-left+1,rows=bottom-top+1;
  const DWORD tint=currentColor(index);
  int offset=(dim-rows)/2;
  for(int y=0;y<size;y++)for(int x=0;x<size;x++){
   unsigned total=0;
   for(int yy=0;yy<s;yy++)for(int xx=0;xx<s;xx++){
    int px=s*x+xx,py=s*y+yy;
    int a=drawn>dim-4?left+MulDiv(px-2,drawn,dim-4):left+px-(dim-drawn)/2;
    int b=top+py-offset;
    if(a>=0&&a<wide&&b>=0&&b<dim)total+=src[b*wide+a]&255;
   }
   unsigned alpha=(total+8)/16;
   auto channel=[&](int shift){return ((((tint>>shift)&255)*alpha+127)/255)<<shift;};
   dst[y*size+x]=(alpha<<24)|channel(16)|channel(8)|channel(0);
  }
  SelectObject(hd,prevFont);SelectObject(hd,prev);
  BYTE maskBytes[96*12]{};
  HBITMAP mask=CreateBitmap(size,size,1,1,maskBytes);
  if(mask){ICONINFO ii{};ii.fIcon=TRUE;ii.hbmColor=bitmap;ii.hbmMask=mask;icon=CreateIconIndirect(&ii);DeleteObject(mask);}
 }
 if(face)DeleteObject(face);if(bitmap)DeleteObject(bitmap);if(srcmap)DeleteObject(srcmap);if(hd)DeleteDC(hd);
 return icon;
}
NOTIFYICONDATAW data(int i){
 NOTIFYICONDATAW n{};n.cbSize=sizeof n;n.hWnd=window;n.uID=101+i;n.guidItem=ids[i];n.uFlags=NIF_GUID;return n;
}
void update(int i,int v,const wchar_t* text){
 v=std::clamp(v,0,100);
 NOTIFYICONDATAW n=data(i);
 n.uCallbackMessage=callback;n.uFlags|=NIF_MESSAGE|NIF_TIP|NIF_SHOWTIP;
 wcscpy_s(n.szTip,text);
 if(last[i]!=v||!added[i]||lastColor[i]!=currentColor(i)){
  n.hIcon=paint(i,v);
  if(!n.hIcon)return;
  n.uFlags|=NIF_ICON;
 }else if(!wcscmp(previousTip[i],text))return;
 BOOL ok=Shell_NotifyIconW(added[i]?NIM_MODIFY:NIM_ADD,&n);
 if(ok&&!added[i]){n.uVersion=NOTIFYICON_VERSION_4;Shell_NotifyIconW(NIM_SETVERSION,&n);}
 if(n.hIcon)DestroyIcon(n.hIcon);
 if(ok){wcscpy_s(previousTip[i],text);lastColor[i]=currentColor(i);}
 added[i]=ok!=FALSE;
 last[i]=ok?v:-1;
}
uint64_t ticks(FILETIME t){return (uint64_t(t.dwHighDateTime)<<32)|t.dwLowDateTime;}
void sample(){
 readAccent();
 FILETIME idle{},kernel{},user{};
 wchar_t tips[128]{};
 if(GetSystemTimes(&idle,&kernel,&user)){
  auto total=ticks(kernel)+ticks(user),off=ticks(idle);
  if(prevTotal&&total>prevTotal){
   auto delta=total-prevTotal,rest=std::min(off-prevIdle,delta);
   int n=int((100*(delta-rest)+delta/2)/delta);
   pressure[0].add(n,80,95);
   cpuLog[cursor]=n;cursor=(cursor+1)%10;filled=std::min(filled+1,10);
   int sum=0,peak=0;for(int z=0;z<filled;z++){sum+=cpuLog[z];peak=std::max(peak,cpuLog[z]);}
   swprintf_s(tips,L"CPU  ·  %d%%\nПоследние %d замеров  ·  среднее %d%%  ·  пик %d%%\nКлик — Диспетчер задач",n,filled,(sum+filled/2)/filled,peak);
   update(0,n,tips);
  }
  prevTotal=total;prevIdle=off;
 }
 MEMORYSTATUSEX m{};m.dwLength=sizeof m;
 if(GlobalMemoryStatusEx(&m)&&m.ullTotalPhys){
  auto used=m.ullTotalPhys-m.ullAvailPhys;
  int n=int((used*100+m.ullTotalPhys/2)/m.ullTotalPhys);
  pressure[1].add(n,85,93);
  swprintf_s(tips,L"RAM  ·  %d%%  ·  доступно %.1f ГиБ\nЗанято %.1f из %.1f ГиБ\nКлик — Диспетчер задач",n,m.ullAvailPhys/1073741824.,used/1073741824.,m.ullTotalPhys/1073741824.);
  update(1,n,tips);
 }
}
void manager(){
 wchar_t path[MAX_PATH]{};
 if(GetSystemDirectoryW(path,MAX_PATH)<MAX_PATH-14){
  wcscat_s(path,L"\\Taskmgr.exe");
  ShellExecuteW(nullptr,L"open",path,nullptr,nullptr,SW_SHOWNORMAL);
 }
}
void popup(int i){
 if(menuOpen)return; menuOpen=true;
 HMENU menu=CreatePopupMenu();POINT pos{};GetCursorPos(&pos);
 AppendMenuW(menu,MF_STRING|MF_GRAYED,0,i?L"RAM  ·  Занятая память, %":L"CPU  ·  Загрузка процессора, %");
 AppendMenuW(menu,MF_STRING,1,L"Диспетчер задач");
 HMENU colors=CreatePopupMenu();
 for(int k=0;k<choices;k++)AppendMenuW(colors,MF_STRING,10+k,palette[k].name);
 AppendMenuW(colors,MF_STRING,10+choices,L"Следовать палитре Afterglow");
 CheckMenuRadioItem(colors,10,10+choices,10+scheme,MF_BYCOMMAND);
 AppendMenuW(colors,MF_SEPARATOR,0,nullptr);
 AppendMenuW(colors,MF_STRING,30,L"Случайная пара");
 AppendMenuW(menu,MF_POPUP,(UINT_PTR)colors,L"Цвета");
 AppendMenuW(menu,MF_SEPARATOR,0,nullptr);
 AppendMenuW(menu,MF_STRING,2,L"Закрыть оба индикатора");
 SetForegroundWindow(window);
 UINT command=TrackPopupMenu(menu,TPM_RETURNCMD|TPM_RIGHTBUTTON|TPM_BOTTOMALIGN,pos.x,pos.y,0,window,nullptr);
 PostMessageW(window,WM_NULL,0,0); DestroyMenu(menu);menuOpen=false;
 if(command==30)command=10+(scheme+1+(GetTickCount64()%(choices-1)))%choices;
 if(command>=10&&command<=10+choices){
  scheme=command-10;checked=0;
  wchar_t number[8];swprintf_s(number,L"%d",scheme);
  WritePrivateProfileStringW(L"Colors",L"Choice",number,fileName);
  last[0]=last[1]=-1;
  sample();
 }
 if(command==1)manager();
 if(command==2)PostMessageW(window,WM_CLOSE,0,0);
}
LRESULT CALLBACK proc(HWND h,UINT msg,WPARAM wp,LPARAM lp){
 if(msg==recreated&&recreated){
  added[0]=added[1]=false;last[0]=last[1]=-1;sample();return 0;
 }
 switch(msg){
 case WM_TIMER:
  if(wp==1){KillTimer(h,1);SetCoalescableTimer(h,2,period,nullptr,400);}
  sample();return 0;
 case WM_DISPLAYCHANGE:case WM_DPICHANGED: last[0]=last[1]=-1;return 0;
 case callback:{
  int index=HIWORD(lp)-101;if(index<0||index>1)return 0;
  if(LOWORD(lp)==WM_CONTEXTMENU)popup(index);
  else if(LOWORD(lp)==NIN_SELECT||LOWORD(lp)==NIN_KEYSELECT)manager();
  return 0;
 }
 case WM_DESTROY:
  for(int i=0;i<2;i++){auto n=data(i);Shell_NotifyIconW(NIM_DELETE,&n);}
  PostQuitMessage(0);return 0;
 }
 return DefWindowProcW(h,msg,wp,lp);
}
}
#ifndef TEST_ICONS
int WINAPI wWinMain(HINSTANCE inst,HINSTANCE,LPWSTR,int){
 HANDLE guard=CreateMutexW(nullptr,FALSE,L"Local\\Tray.CPU.RAM.Native.v1");
 if(!guard||GetLastError()==ERROR_ALREADY_EXISTS)return 0;
 SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
 CoInitializeEx(nullptr,COINIT_APARTMENTTHREADED);
 readChoice();
 WNDCLASSW w{};w.lpfnWndProc=proc;w.hInstance=inst;w.lpszClassName=cls;
 if(!RegisterClassW(&w))return 1;
 recreated=RegisterWindowMessageW(L"TaskbarCreated");
 window=CreateWindowExW(WS_EX_TOOLWINDOW,cls,L"CPU + RAM",WS_POPUP,0,0,0,0,nullptr,nullptr,inst,nullptr);
 if(!window)return 2;
 FILETIME a{},b{},c{};
 if(GetSystemTimes(&a,&b,&c)){prevTotal=ticks(b)+ticks(c);prevIdle=ticks(a);}
 if(!SetTimer(window,1,400,nullptr))return 3;
 MSG m;while(GetMessageW(&m,nullptr,0,0)>0){TranslateMessage(&m);DispatchMessageW(&m);}
 CoUninitialize();CloseHandle(guard);return 0;
}
#endif
