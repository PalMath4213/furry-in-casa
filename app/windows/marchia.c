// marchia programma.exe marchio.dll: mette nel programma icona e nome presi dalla dll
#include <windows.h>
#include <stdio.h>
static HANDLE a; static int fatti, togli;
static BOOL CALLBACK lingua(HMODULE m, LPCWSTR t, LPCWSTR n, WORD l, LONG_PTR p) {
  if (togli) { fatti += UpdateResourceW(a, t, n, l, NULL, 0); return TRUE; }
  HRSRC r = FindResourceExW(m, t, n, l);
  fatti += UpdateResourceW(a, t, n, 1033, LockResource(LoadResource(m, r)), SizeofResource(m, r));
  return TRUE;
}
static BOOL CALLBACK nome(HMODULE m, LPCWSTR t, LPWSTR n, LONG_PTR p) { return EnumResourceLanguagesW(m, t, n, lingua, p); }
static void tutte(HMODULE m) {
  EnumResourceNamesW(m, (LPCWSTR)RT_GROUP_ICON, nome, 0);
  EnumResourceNamesW(m, (LPCWSTR)RT_ICON, nome, 0);
  EnumResourceNamesW(m, (LPCWSTR)RT_VERSION, nome, 0);
}
int wmain(int c, wchar_t **v) {
  if (c < 3) return 2;
  // una copia da leggere: il programma da cambiare non può essere aperto
  if (!CopyFileW(v[1], L"vecchio.tmp", FALSE)) return 3;
  HMODULE v0 = LoadLibraryExW(L"vecchio.tmp", 0, LOAD_LIBRARY_AS_DATAFILE), n = LoadLibraryExW(v[2], 0, LOAD_LIBRARY_AS_DATAFILE);
  if (!v0 || !n || !(a = BeginUpdateResourceW(v[1], FALSE))) return 4;
  togli = 1; tutte(v0); int tolti = fatti; fatti = togli = 0; tutte(n);
  if (!fatti || !EndUpdateResourceW(a, FALSE)) return 5;
  printf("tolti %d, messi %d\n", tolti, fatti);
  FreeLibrary(v0); DeleteFileW(L"vecchio.tmp"); return 0;
}
