using System;
using System.Runtime.InteropServices;
[ComImport,Guid("26E4185F-0528-475F-ACAF-ABE89BA6017D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IUserTheme { string DisplayName {get;} }
[ComImport,Guid("C1E8C83E-845D-4D95-81DB-E283FDFFC000"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IUserThemes {
 void Initialize(int flags);void Reserved1();void Reserved2();void Reserved3();void Reserved4();
 void Count(out int count);void At(int i,out IUserTheme theme);void Disabled(int i,out int value);void Current(out int value);
 [PreserveSig] int Select(IntPtr parent,int index,int apply,int ignored,int flags);
}
[ComImport,Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IDesktopWallpaper {
 void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)]string id,[MarshalAs(UnmanagedType.LPWStr)]string path);
 void GetWallpaper([MarshalAs(UnmanagedType.LPWStr)]string id,[MarshalAs(UnmanagedType.LPWStr)]out string path);
 void GetMonitorDevicePathAt(uint i,[MarshalAs(UnmanagedType.LPWStr)]out string id);
 void GetMonitorDevicePathCount(out uint n);
 void GetMonitorRECT(); void SetBackgroundColor();void GetBackgroundColor();void SetPosition();void GetPosition();
 void SetSlideshow();void GetSlideshow();void SetSlideshowOptions();
 void GetSlideshowOptions(out uint opt,out uint delay);
 void AdvanceSlideshow([MarshalAs(UnmanagedType.LPWStr)]string id,uint dir);
 void GetStatus(out uint status);
}
public static class Afterglow {
 public static string Theme(string name) {
  var mgr=(IUserThemes)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("9324DA94-50EC-4A14-A770-E90CA03E7C8F")));
  mgr.Initialize(0);int n,cur;mgr.Count(out n);mgr.Current(out cur);int index=-1;
  for(int i=0;i<n;i++){IUserTheme item;mgr.At(i,out item);if(item==null)continue;
   if(item.DisplayName==name){if(index!=-1)throw new Exception("Duplicate theme");index=i;}
  }
  if(name.Length>0){
   if(index==-1)throw new Exception("Theme not registered: "+name);
   int disabled;mgr.Disabled(index,out disabled);if(disabled!=0)throw new Exception("Theme disabled");
   int hr=mgr.Select(IntPtr.Zero,index,1,2|4|16|32,0);Marshal.ThrowExceptionForHR(hr);
   mgr.Current(out cur);if(cur!=index)throw new Exception("Selection failed");
  }
  IUserTheme current;mgr.At(cur,out current);return current.DisplayName;
 }
 static IDesktopWallpaper Desktop(){return (IDesktopWallpaper)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD")));}
 public static string Wall(bool next){
  var desk=Desktop();string id,path;desk.GetMonitorDevicePathAt(0,out id);desk.GetWallpaper(id,out path);
  if(next){
    desk.AdvanceSlideshow(null,0);
    for(int k=0;k<32;k++){System.Threading.Thread.Sleep(125);string p;desk.GetWallpaper(id,out p);if(p!=path)return p;}
  }
  return path;
 }
 public static string Info(){var d=Desktop();uint s,o,i;d.GetStatus(out s);d.GetSlideshowOptions(out o,out i);return String.Format("Status {0} Shuffle {1} Delay {2}",s,o,i);}
}
