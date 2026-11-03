# CareNest - Elderly Care Booking and Matching System

CareNest is a web and mobile platform that connects families with caregivers for elderly care services.

## Repository Structure

- `Backend/CareNest_API`: ASP.NET Core Web API (.NET 8)
- `Backend/CareNest_API.Tests`: Unit test project
- `UI/CareNest_Web`: ASP.NET Core Web UI (.NET 9)
- `Mobile`: Flutter mobile application (to be developed)
- `Database`: SQL scripts and seed data

## Prerequisites

- Visual Studio 2022
- .NET SDK 8.x and 9.x
- SQL Server or SQL Server LocalDB
- Git

## Run Backend

For synchronized Windows Development startup (API + Flutter Web or ASP.NET Web),
see [scripts/README.md](scripts/README.md). The launcher derives the Frontend API
URL from the Backend launch profile instead of duplicating ports in source code.

1. Open `Backend/CareNest_BackEnd.sln`.
2. Configure the local database connection in `appsettings.Development.json`.
3. Run the CareNest_API project.
4. Open Swagger in the browser.

## Run Web UI

1. Open `UI/CareNest_Web.sln`.
2. Run the CareNest_Web project.
3. Configure the API URL in the UI configuration if needed.

## Branching Strategy

- `main`: Stable, demo-ready version.
- `develop`: Shared integration branch.
- `feature/<feature-name>`: New feature development.
- `fix/<bug-name>`: Bug fix branch.
