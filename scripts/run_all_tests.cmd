@echo off
rem Runs the Quiz Arena auto-test script from the Windows command prompt.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run_all_tests.ps1" %*
exit /b %ERRORLEVEL%
