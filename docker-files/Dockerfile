FROM mcr.microsoft.com/dotnet/aspnet:10.0@sha256:aac50ceef10391e78a899e3d2ccd00bbafa2dcb56ccf4586cbccf00edb84fc21 AS base
ENV ASPNETCORE_HTTP_PORTS="" ASPNETCORE_URLS=http://+:80
WORKDIR /app

FROM mcr.microsoft.com/dotnet/sdk:10.0@sha256:8c6edfb26c85153f236d26efebd9ad349aec403583f343f201ee67838b23658d AS build
WORKDIR /src
COPY ./WorkflowServer.CallbackApi WorkflowServer.CallbackApi/
RUN dotnet restore WorkflowServer.CallbackApi/WorkflowServer.CallbackApi.csproj --source https://api.nuget.org/v3/index.json
WORKDIR /src/WorkflowServer.CallbackApi
RUN dotnet clean WorkflowServer.CallbackApi.csproj -c Release -o /app
RUN dotnet build WorkflowServer.CallbackApi.csproj -c Release -o /app

FROM build AS publish
WORKDIR /src/WorkflowServer.CallbackApi
RUN dotnet publish WorkflowServer.CallbackApi.csproj -c Release -o /app

FROM base AS final
WORKDIR /app/WorkflowServer.CallbackApi
COPY --from=publish /app ./bin

RUN rm -rf ./bin/backups
RUN mkdir ./bin/backups

RUN groupmod --new-name wfs-callback-api ubuntu \
    && usermod --login wfs-callback-api --home /home/wfs-callback-api --move-home --groups '' ubuntu \
    && chown -R wfs-callback-api:wfs-callback-api /app

USER wfs-callback-api

WORKDIR /app/WorkflowServer.CallbackApi/bin
ENTRYPOINT ["dotnet", "WorkflowServer.CallbackApi.dll"]
