

rem D:\TexturePacker\bin\TexturePacker.exe  --help
rem pause

rem 注：不要设大于2048的size 某些手机、模拟器会有问题！！！！

set PARAM=--format xml --max-size 2048 --shape-padding 2 --border-padding 2 --disable-rotation --algorithm MaxRects --opt RGBA8888 --no-trim 

set INPUT1= uitex
set OUTPT1= --sheet ./uitex.png --data ./uitex.xml


set INPUT2= uitex2
set OUTPT2= --sheet ./uitex2.png --data ./uitex2.xml


set INPUT3= uitex3
set OUTPT3= --sheet ./uitex3.png --data ./uitex3.xml


set INPUT4= uitcomm1
set OUTPT4= --sheet ./uicomm1.png --data ./uitcomm1.xml


set INPUT5= uitpc
set OUTPT5= --sheet ./uipc.png --data ./uitpc.xml


set INPUT6= uitex4
set OUTPT6= --sheet ./uitex4.png --data ./uitex4.xml

set INPUT7= ar
set OUTPT7= --sheet ./uitexar.png --data ./uitexar.xml

D:\TexturePacker\bin\TexturePacker.exe  %INPUT1%  %PARAM%  --width 2048 --height 2048  %OUTPT1%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT2%  %PARAM%  --width 2048 --height 2048  %OUTPT2%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT3%  %PARAM%  --width 2048 --height 2048  %OUTPT3%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT4%  %PARAM%  %OUTPT4%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT5%  %PARAM%  %OUTPT5%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT6%  %PARAM%  --width 2048 --height 2048  %OUTPT6%

D:\TexturePacker\bin\TexturePacker.exe  %INPUT7%  %PARAM%  --width 2048 --height 2048  %OUTPT7%

rem  ==============================================================
rem  =============  开始制作ios pvr文件，按任意键继续  ============
rem  =============  直接关闭窗口可跳过    =========================
pause

tp_old_pvr.bat

pause
