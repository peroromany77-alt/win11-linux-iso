@echo off
copy /b part.00+part.01+part.02+part.03+part.04+part.05+part.06+part.07+part.08+part.09+part.10+part.11+part.12+part.13+part.14+part.15+part.16+part.17+part.18+part.19+part.20+part.21+part.22+part.23+part.24 Win11-Linux-24.04-amd64.iso
certutil -hashfile Win11-Linux-24.04-amd64.iso SHA256
echo Expected: c7509357d73a7015c23fc4557e51f5f1a576b5bd9cd593b1fd013bb89604f243
pause
