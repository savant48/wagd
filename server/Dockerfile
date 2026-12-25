FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY src/RmfRequests/RmfRequests.csproj RmfRequests/
RUN dotnet restore RmfRequests/RmfRequests.csproj
COPY src/RmfRequests/ RmfRequests/
RUN dotnet publish RmfRequests/RmfRequests.csproj -c Release -o /app --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .
# Named volume успадковує власника теки з образу.
RUN mkdir -p /data/uploads /data/keys /data/tmp && chown -R $APP_UID:$APP_UID /data
USER $APP_UID
ENV ASPNETCORE_HTTP_PORTS=8080 DataDir=/data ASPNETCORE_TEMP=/data/tmp
EXPOSE 8080
ENTRYPOINT ["dotnet", "RmfRequests.dll"]
