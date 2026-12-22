@echo off
setlocal EnableExtensions EnableDelayedExpansion
rem ============================================================================
rem  v2.36 launcher (static network weights, joint sensitivity; see the version
rem  note in the model). Modes:
rem    main  = worlds 1-30: 7 core scenarios + policy variants, 42 launches, about 3-4 h
rem    ext   = worlds 31-60 + 120 organisations, 27 launches, about 3 h
rem    sens  = one-at-a-time weight sensitivity, 54 launches, about 4-5 h
rem    cap   = capacity spread s = 0 ... 1.5, worlds 1-30, and s = 0.5, 1.0 on
rem            worlds 31-60, with organisation logs, 48 launches, about 4-5 h
rem    lhs   = joint sensitivity, 40 parameter sets, 32 launches of 250 runs,
rem            about 5-8 h
rem  Start with cap: its first launch (s = 0, worlds 1-10) is the quick check of
rem  the new network. Any two modes can run in parallel (two windows). Finished
rem  launches are skipped when a mode is started again. Usage: run_v236.bat [mode]
rem ============================================================================

set "GAMA_HEADLESS=J:\Gama\headless\gama-headless.bat"
set "TIMEOUT_MAIN=30"
set "TIMEOUT_EXT=30"
set "TIMEOUT_SENS=30"
set "TIMEOUT_CAP=40"
set "TIMEOUT_LHS=90"
set "TIMEOUT_SCALE4=120"

cd /d "%~dp0"
set "MODELDIR=%~dp0"
set "MODE=%~1"
if not defined MODE (
    echo   main = worlds 1-30, about 3-4 hours
    echo   ext  = worlds 31-60 and 120 organisations, about 3 hours
    echo   sens = weight sensitivity, about 4-5 hours
    echo   cap  = capacity spread, about 4-5 hours ^(start with this one^)
    echo   lhs  = joint sensitivity, about 5-8 hours
    set /p "MODE=Which run? (main/ext/sens/cap/lhs): "
)
set "TLIMIT="
if /i "%MODE%"=="main" set "TLIMIT=%TIMEOUT_MAIN%"
if /i "%MODE%"=="ext" set "TLIMIT=%TIMEOUT_EXT%"
if /i "%MODE%"=="sens" set "TLIMIT=%TIMEOUT_SENS%"
if /i "%MODE%"=="cap" set "TLIMIT=%TIMEOUT_CAP%"
if /i "%MODE%"=="lhs" set "TLIMIT=%TIMEOUT_LHS%"
if not defined TLIMIT (
    echo Unknown choice "%MODE%". Use main, ext, sens, cap or lhs.
    pause
    exit /b 1
)
set "RESULTS=%MODELDIR%Results\2_36_%MODE%"

if not exist "%GAMA_HEADLESS%" (
    echo Not found: "%GAMA_HEADLESS%"
    echo Set GAMA_HEADLESS near the top of this file.
    pause
    exit /b 1
)
if not exist "%MODELDIR%bdi-hierarchy-reworked_v2.36.gaml" (
    echo bdi-hierarchy-reworked_v2.36.gaml is not in this folder.
    pause
    exit /b 1
)
if not exist "%MODELDIR%run_launch.ps1" (
    echo run_launch.ps1 is not in this folder.
    pause
    exit /b 1
)

if not exist "%RESULTS%" mkdir "%RESULTS%"
if not exist "%RESULTS%\logs" mkdir "%RESULTS%\logs"
set "LOG=%RESULTS%\logs\launcher_log.txt"
echo.>> "%LOG%"
echo Session started %DATE% %TIME%, mode %MODE%, time limit %TLIMIT% min>> "%LOG%"
echo GAMA headless: %GAMA_HEADLESS%>> "%LOG%"
echo Using %GAMA_HEADLESS%
echo Results and logs: %RESULTS%
echo.

set /a NUM=0
set /a NDONE=0
set /a NSKIP=0
set /a NFAIL=0
set "FAILED="
set "FIRST=1"
goto run_%MODE%

:run_main
for %%L in (baseline_w01_10 ^
        gov_uniform_w01_10 ^
        gov_sme_w01_10 ^
        topdown_w01_10 ^
        bottomup_w01_10 ^
        inertia_bureaucracy_w01_10 ^
        inertia_resourcebuffer_w01_10 ^
        baseline_w11_20 ^
        gov_uniform_w11_20 ^
        gov_sme_w11_20 ^
        topdown_w11_20 ^
        bottomup_w11_20 ^
        inertia_bureaucracy_w11_20 ^
        inertia_resourcebuffer_w11_20 ^
        baseline_w21_30 ^
        gov_uniform_w21_30 ^
        gov_sme_w21_30 ^
        topdown_w21_30 ^
        bottomup_w21_30 ^
        inertia_bureaucracy_w21_30 ^
        inertia_resourcebuffer_w21_30 ^
        baseline_c15_w01_10 ^
        gov_uniform_b025_w01_10 ^
        gov_uniform_b100_w01_10 ^
        gov_sme_b025_w01_10 ^
        gov_sme_b100_w01_10 ^
        gov_uniform_rb_w01_10 ^
        gov_sme_rb_w01_10 ^
        baseline_c15_w11_20 ^
        gov_uniform_b025_w11_20 ^
        gov_uniform_b100_w11_20 ^
        gov_sme_b025_w11_20 ^
        gov_sme_b100_w11_20 ^
        gov_uniform_rb_w11_20 ^
        gov_sme_rb_w11_20 ^
        baseline_c15_w21_30 ^
        gov_uniform_b025_w21_30 ^
        gov_uniform_b100_w21_30 ^
        gov_sme_b025_w21_30 ^
        gov_sme_b100_w21_30 ^
        gov_uniform_rb_w21_30 ^
        gov_sme_rb_w21_30) do (
    call :launch %%L
    if "!STOP!"=="1" goto stopped
)
goto summary

:run_ext
for %%L in (baseline_w31_40 ^
        gov_uniform_w31_40 ^
        gov_sme_w31_40 ^
        topdown_w31_40 ^
        bottomup_w31_40 ^
        inertia_bureaucracy_w31_40 ^
        inertia_resourcebuffer_w31_40 ^
        baseline_w41_50 ^
        gov_uniform_w41_50 ^
        gov_sme_w41_50 ^
        topdown_w41_50 ^
        bottomup_w41_50 ^
        inertia_bureaucracy_w41_50 ^
        inertia_resourcebuffer_w41_50 ^
        baseline_w51_60 ^
        gov_uniform_w51_60 ^
        gov_sme_w51_60 ^
        topdown_w51_60 ^
        bottomup_w51_60 ^
        inertia_bureaucracy_w51_60 ^
        inertia_resourcebuffer_w51_60 ^
        scale4_baseline_w01_10 ^
        scale4_gov_sme_w01_10 ^
        scale4_baseline_w11_20 ^
        scale4_gov_sme_w11_20 ^
        scale4_baseline_w21_30 ^
        scale4_gov_sme_w21_30) do (
    call :launch %%L
    if "!STOP!"=="1" goto stopped
)
goto summary

:run_sens
for %%L in (sens_prob_cost_050_w01_10 ^
        sens_prob_cost_150_w01_10 ^
        sens_in_know_050_w01_10 ^
        sens_in_know_150_w01_10 ^
        sens_precus_050_w01_10 ^
        sens_precus_150_w01_10 ^
        sens_premar_050_w01_10 ^
        sens_premar_150_w01_10 ^
        sens_com_050_w01_10 ^
        sens_com_150_w01_10 ^
        sens_man_050_w01_10 ^
        sens_man_150_w01_10 ^
        sens_emp_050_w01_10 ^
        sens_emp_150_w01_10 ^
        sens_govfin_050_w01_10 ^
        sens_govfin_150_w01_10 ^
        sens_govleg_050_w01_10 ^
        sens_govleg_150_w01_10 ^
        sens_prob_cost_050_w11_20 ^
        sens_prob_cost_150_w11_20 ^
        sens_in_know_050_w11_20 ^
        sens_in_know_150_w11_20 ^
        sens_precus_050_w11_20 ^
        sens_precus_150_w11_20 ^
        sens_premar_050_w11_20 ^
        sens_premar_150_w11_20 ^
        sens_com_050_w11_20 ^
        sens_com_150_w11_20 ^
        sens_man_050_w11_20 ^
        sens_man_150_w11_20 ^
        sens_emp_050_w11_20 ^
        sens_emp_150_w11_20 ^
        sens_govfin_050_w11_20 ^
        sens_govfin_150_w11_20 ^
        sens_govleg_050_w11_20 ^
        sens_govleg_150_w11_20 ^
        sens_prob_cost_050_w21_30 ^
        sens_prob_cost_150_w21_30 ^
        sens_in_know_050_w21_30 ^
        sens_in_know_150_w21_30 ^
        sens_precus_050_w21_30 ^
        sens_precus_150_w21_30 ^
        sens_premar_050_w21_30 ^
        sens_premar_150_w21_30 ^
        sens_com_050_w21_30 ^
        sens_com_150_w21_30 ^
        sens_man_050_w21_30 ^
        sens_man_150_w21_30 ^
        sens_emp_050_w21_30 ^
        sens_emp_150_w21_30 ^
        sens_govfin_050_w21_30 ^
        sens_govfin_150_w21_30 ^
        sens_govleg_050_w21_30 ^
        sens_govleg_150_w21_30) do (
    call :launch %%L
    if "!STOP!"=="1" goto stopped
)
goto summary

:run_cap
for %%L in (cap000_baseline_w01_10 ^
        cap000_baseline_w11_20 ^
        cap000_baseline_w21_30 ^
        cap050_baseline_w01_10 ^
        cap050_gov_uniform_w01_10 ^
        cap050_gov_sme_w01_10 ^
        cap050_baseline_w11_20 ^
        cap050_gov_uniform_w11_20 ^
        cap050_gov_sme_w11_20 ^
        cap050_baseline_w21_30 ^
        cap050_gov_uniform_w21_30 ^
        cap050_gov_sme_w21_30 ^
        cap100_baseline_w01_10 ^
        cap100_gov_uniform_w01_10 ^
        cap100_gov_sme_w01_10 ^
        cap100_baseline_w11_20 ^
        cap100_gov_uniform_w11_20 ^
        cap100_gov_sme_w11_20 ^
        cap100_baseline_w21_30 ^
        cap100_gov_uniform_w21_30 ^
        cap100_gov_sme_w21_30 ^
        cap150_baseline_w01_10 ^
        cap150_gov_uniform_w01_10 ^
        cap150_gov_sme_w01_10 ^
        cap150_baseline_w11_20 ^
        cap150_gov_uniform_w11_20 ^
        cap150_gov_sme_w11_20 ^
        cap150_baseline_w21_30 ^
        cap150_gov_uniform_w21_30 ^
        cap150_gov_sme_w21_30 ^
        cap050_baseline_w31_40 ^
        cap050_gov_uniform_w31_40 ^
        cap050_gov_sme_w31_40 ^
        cap050_baseline_w41_50 ^
        cap050_gov_uniform_w41_50 ^
        cap050_gov_sme_w41_50 ^
        cap050_baseline_w51_60 ^
        cap050_gov_uniform_w51_60 ^
        cap050_gov_sme_w51_60 ^
        cap100_baseline_w31_40 ^
        cap100_gov_uniform_w31_40 ^
        cap100_gov_sme_w31_40 ^
        cap100_baseline_w41_50 ^
        cap100_gov_uniform_w41_50 ^
        cap100_gov_sme_w41_50 ^
        cap100_baseline_w51_60 ^
        cap100_gov_uniform_w51_60 ^
        cap100_gov_sme_w51_60) do (
    call :launch %%L
    if "!STOP!"=="1" goto stopped
)
goto summary

:run_lhs
for %%L in (lhs_g0_s000_gov_uniform ^
        lhs_g0_s000_gov_sme ^
        lhs_g0_s100_gov_uniform ^
        lhs_g0_s100_gov_sme ^
        lhs_g1_s000_gov_uniform ^
        lhs_g1_s000_gov_sme ^
        lhs_g1_s100_gov_uniform ^
        lhs_g1_s100_gov_sme ^
        lhs_g2_s000_gov_uniform ^
        lhs_g2_s000_gov_sme ^
        lhs_g2_s100_gov_uniform ^
        lhs_g2_s100_gov_sme ^
        lhs_g3_s000_gov_uniform ^
        lhs_g3_s000_gov_sme ^
        lhs_g3_s100_gov_uniform ^
        lhs_g3_s100_gov_sme ^
        lhs_g4_s000_gov_uniform ^
        lhs_g4_s000_gov_sme ^
        lhs_g4_s100_gov_uniform ^
        lhs_g4_s100_gov_sme ^
        lhs_g5_s000_gov_uniform ^
        lhs_g5_s000_gov_sme ^
        lhs_g5_s100_gov_uniform ^
        lhs_g5_s100_gov_sme ^
        lhs_g6_s000_gov_uniform ^
        lhs_g6_s000_gov_sme ^
        lhs_g6_s100_gov_uniform ^
        lhs_g6_s100_gov_sme ^
        lhs_g7_s000_gov_uniform ^
        lhs_g7_s000_gov_sme ^
        lhs_g7_s100_gov_uniform ^
        lhs_g7_s100_gov_sme) do (
    call :launch %%L
    if "!STOP!"=="1" goto stopped
)
goto summary

:stopped
echo.
echo Stopped after the first launch. See %RESULTS%\logs
echo Stopped after the first launch>> "%LOG%"
pause
exit /b 1

:summary
echo Session finished %DATE% %TIME%: !NDONE! done, !NSKIP! skipped as already done, !NFAIL! failed !FAILED!>> "%LOG%"
echo.
echo Finished: !NDONE! launches done, !NSKIP! already done earlier, !NFAIL! failed.
if not "!FAILED!"=="" (
    echo Failed: !FAILED!
    echo Start the script again to retry only the failed launches.
)
echo Results: %RESULTS%
echo Log:     %LOG%
pause
exit /b 0

rem ---- one launch, with time limit, output check and one retry -------------
:launch
set "LABEL=%~1"
set "EXP=100"
if "%LABEL:~0,5%"=="diag_" set "EXP=10"
if "%LABEL:~-4%"=="_w07" set "EXP=10"
if "%LABEL:~0,4%"=="lhs_" set "EXP=250"
set "TL=%TLIMIT%"
if "%LABEL:~0,7%"=="scale4_" set "TL=%TIMEOUT_SCALE4%"
if "%LABEL:~0,7%"=="scale4_" set "TL=%TIMEOUT_SCALE4%"
if "%LABEL%"=="scale4_timing" set "TL=%TIMEOUT_TIMING%"
if "%LABEL%"=="scale4_timing" set "EXP=2"
set "STOP=0"
set /a NUM+=1
if exist "%RESULTS%\done_%LABEL%.txt" (
    echo [%TIME%] !NUM!  %LABEL%  already done, skipped
    echo [%DATE% %TIME%] skip  %LABEL% ^(already done^)>> "%LOG%"
    set /a NSKIP+=1
    exit /b 0
)
set /a TRY=0
:launch_try
set /a TRY+=1
del /q "%RESULTS%\v2.36_%LABEL%.csv" "%RESULTS%\v2.36_%LABEL%_*.csv" 2>nul
set "CON=%RESULTS%\logs\%LABEL%_try!TRY!_console.txt"
echo [%TIME%] !NUM!  %LABEL%  ^(try !TRY!^)
echo [%DATE% %TIME%] start %LABEL% try !TRY!>> "%LOG%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%MODELDIR%run_launch.ps1" -HeadlessBat "%GAMA_HEADLESS%" -Plan "%MODELDIR%plan_v236_%LABEL%.xml" -OutDir "%RESULTS%\logs\%LABEL%_try!TRY!" -Console "!CON!" -Milestones "%RESULTS%\v2.36_%LABEL%_group_milestones.csv" -Expected !EXP! -TimeoutMin !TL! >> "%LOG%" 2>&1
set "RC=!ERRORLEVEL!"
echo [%DATE% %TIME%] end   %LABEL% try !TRY! code !RC!>> "%LOG%"
if "!FIRST!"=="1" (
    findstr /c:"GAMA version 1." "!CON!" >nul && (
        echo This is an old GAMA 1.x installation, not 2025.6.4.
        set "STOP=1"
        exit /b 0
    )
    if "!RC!"=="0" set "FIRST=0"
    if not "!RC!"=="0" if !TRY! GEQ 2 (
        if exist "%RESULTS%\v2.36_%LABEL%*.csv" (
            if not exist "%RESULTS%\logs\%LABEL%_try!TRY!_partial" mkdir "%RESULTS%\logs\%LABEL%_try!TRY!_partial"
            move /y "%RESULTS%\v2.36_%LABEL%*.csv" "%RESULTS%\logs\%LABEL%_try!TRY!_partial\" >nul
        )
        echo The first launch failed twice. Last lines of its console output:
        powershell -NoProfile -Command "Get-Content -Tail 25 '!CON!'"
        set "STOP=1"
        exit /b 0
    )
)
if "!RC!"=="0" (
    echo done %DATE% %TIME%> "%RESULTS%\done_%LABEL%.txt"
    set /a NDONE+=1
    exit /b 0
)
echo     code !RC!, see !CON!
rem keep the partial output of a failed try for diagnosis
if exist "%RESULTS%\v2.36_%LABEL%*.csv" (
    if not exist "%RESULTS%\logs\%LABEL%_try!TRY!_partial" mkdir "%RESULTS%\logs\%LABEL%_try!TRY!_partial"
    move /y "%RESULTS%\v2.36_%LABEL%*.csv" "%RESULTS%\logs\%LABEL%_try!TRY!_partial\" >nul
)
if !TRY! LSS 2 goto launch_try
set /a NFAIL+=1
set "FAILED=!FAILED! %LABEL%"
exit /b 0
