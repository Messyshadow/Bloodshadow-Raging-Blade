@echo off
setlocal
if not defined PHYSX set PHYSX=E:\git_project\games\engine\AIGameEngine\depends\PhysX\physx
if not defined GODOT_SRC set GODOT_SRC=E:\SourceCode\Games\engine\big_engine\godot
if not defined VSCMD_VER call "D:\Microsoft Visual Studio\2019\Enterprise\VC\Auxiliary\Build\vcvars64.bat"
set LIBS=%PHYSX%\bin\win.x86_64.vc143.md\release
if not exist qa mkdir qa
cl /nologo /O2 /EHsc /MD /std:c++17 /DNDEBUG /I"%PHYSX%\include" /I"%GODOT_SRC%\core\extension" /LD source\shards.cpp /Foqa\shards.obj /Febin\foundry.dll /link /INCLUDE:__imp_PxCreateCollection /IMPLIB:qa\foundry.lib /LIBPATH:"%LIBS%" PhysX_64.lib PhysXCommon_64.lib PhysXFoundation_64.lib
if errorlevel 1 exit /b 1
for %%i in (PhysX_64 PhysXCommon_64 PhysXFoundation_64 PhysXCooking_64) do copy /y "%LIBS%\%%i.dll" bin\
copy /y "%PHYSX%\..\LICENSE.md" bin\PhysX-LICENSE.md
