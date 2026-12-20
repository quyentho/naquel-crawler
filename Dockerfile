FROM mcr.microsoft.com/dotnet/aspnet:7.0 AS base
# The .NET 7 images are Debian 11 (bullseye). Its LTS ended in Aug 2026 and the packages moved to
# archive.debian.org, so apt-get on deb.debian.org now 404s (WES-89).
RUN sed -i -e 's#http://deb.debian.org/debian-security#http://archive.debian.org/debian-security#' \
           -e 's#http://deb.debian.org/debian#http://archive.debian.org/debian#' /etc/apt/sources.list \
    && sed -i '/bullseye-updates/d' /etc/apt/sources.list \
    && apt-get -o Acquire::Check-Valid-Until=false update \
    && apt-get install -y --no-install-recommends xorg openbox libnss3 libasound2 \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
EXPOSE 80
EXPOSE 443

FROM mcr.microsoft.com/dotnet/sdk:7.0 AS build
ARG BUILD_CONFIGURATION=Release
WORKDIR /src
COPY ["NaqelExpressCrawl/NaqelExpressCrawl.csproj", "NaqelExpressCrawl/"]
COPY ["CrawlingService/CrawlingService.csproj", "CrawlingService/"]
RUN dotnet restore "NaqelExpressCrawl/NaqelExpressCrawl.csproj"
COPY . .
WORKDIR "/src/NaqelExpressCrawl"
RUN dotnet build "NaqelExpressCrawl.csproj" -c $BUILD_CONFIGURATION -o /app/build

FROM build AS publish
ARG BUILD_CONFIGURATION=Release
RUN dotnet publish "NaqelExpressCrawl.csproj" -c $BUILD_CONFIGURATION -o /app/publish /p:UseAppHost=false

FROM base AS final
# to run chrome browser in docker
WORKDIR /app
COPY --from=publish /app/publish .
ENTRYPOINT ["dotnet", "NaqelExpressCrawl.dll"]
