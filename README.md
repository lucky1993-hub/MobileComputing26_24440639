# Smart Task Manager

### MCS4302 -- Mobile Computing Project

An offline-first task management mobile application built with Flutter,
SQLite, FastAPI and PostgreSQL. The application allows users to manage
tasks locally when network connectivity is unavailable and synchronize
pending changes with a remote backend when connectivity is restored.

## Project overview

Smart Task Manager is designed to reduce dependence on continuous
internet connectivity. Task data is stored locally in SQLite, while a
FastAPI backend provides REST API access to a PostgreSQL database.

### Main features

-   Create, view, update and delete tasks.
-   Set task descriptions, priorities and due dates.
-   Mark tasks as completed.
-   Filter tasks by all, pending and completed status.
-   Store task data locally using SQLite.
-   Maintain a synchronization queue for pending local operations.
-   Trigger synchronization manually or when connectivity is restored.
-   Retrieve remote tasks and update the local database.
-   Track synchronization state using local task metadata.
-   Apply timestamp-based conflict handling.

## Technology stack

  -----------------------------------------------------------------------
  Component               Technology              Purpose
  ----------------------- ----------------------- -----------------------
  Mobile application      Flutter / Dart          Cross-platform Android
                                                  application and user
                                                  interface

  Local database          SQLite with sqflite     Offline task
                                                  persistence and
                                                  synchronization queue

  Connectivity            connectivity_plus       Detect network
                                                  connectivity changes

  Backend                 Python / FastAPI        REST API services

  ORM                     SQLAlchemy              Backend database
                                                  operations

  Remote database         PostgreSQL              Centralized task
                                                  storage

  API testing             FastAPI Swagger UI      Inspect and test REST
                                                  endpoints

  Database inspection     pgAdmin / Android       Inspect remote and
                          Studio Database         local database records
                          Inspector               
  -----------------------------------------------------------------------

## Architecture

The application follows an offline-first client-server architecture:

1.  The Flutter user interface receives task operations from the user.
2.  The task repository stores and retrieves task records in the local
    SQLite database.
3.  Pending operations are recorded in the local synchronization queue.
4.  The synchronization service processes queued operations and
    communicates with the backend through HTTP REST APIs.
5.  The FastAPI backend validates and processes requests and uses
    SQLAlchemy to access PostgreSQL.
6.  Remote task records are retrieved and reconciled with local records.

The Android Emulator reaches the host machine's FastAPI server using
`http://10.0.2.2:8000`. For a physical Android device, configure the API
base URL to use the development computer's reachable LAN address and
ensure both devices can communicate over the network.

## Repository structure

``` text
MobileComputing26/
├── backend/
│   ├── app/
│   │   ├── main.py
│   │   ├── models.py
│   │   ├── schemas.py
│   │   └── database.py
│   ├── .env.example
│   └── requirements.txt
├── mobile_app/
│   ├── lib/
│   │   ├── database/
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── screens/
│   │   └── services/
│   └── pubspec.yaml
├── docs/
│   ├── MCS4302_Smart_Task_Manager_Project_Report.pdf
│   └── MCS4302_Smart_Task_Manager_Presentation.pptx
├── experiments/
│   └── results/
├── .gitignore
└── README.md
```

The repository may contain additional Flutter platform folders and
backend modules as required by the implementation.

## Prerequisites

Install the following software before running the project:

-   Git
-   Flutter SDK and Dart SDK
-   Android Studio and Android SDK / Android Emulator
-   Python 3
-   PostgreSQL
-   A Python environment capable of installing the backend dependencies

## Backend setup

1.  Create a PostgreSQL database named `smart_task_db`.

2.  Open a terminal in the `backend` directory.

3.  Create and activate a virtual environment:

    **Windows PowerShell**

    ``` powershell
    python -m venv venv
    .\venv\Scripts\Activate.ps1
    ```

4.  Install the backend dependencies:

    ``` powershell
    pip install -r requirements.txt
    ```

5.  Create a local `.env` file based on `.env.example` and set your own
    PostgreSQL connection string:

    ``` text
    DATABASE_URL=postgresql://YOUR_USERNAME:YOUR_PASSWORD@localhost:5432/smart_task_db
    ```

6.  Start the backend from the `backend` directory:

    ``` powershell
    python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
    ```

7.  Open the interactive API documentation:

    -   Swagger UI: `http://127.0.0.1:8000/docs`
    -   Health check: `http://127.0.0.1:8000/health`

Do not commit the real `.env` file or share database passwords. Use
`.env.example` only as a template.

## Mobile application setup

1.  Open a second terminal in the `mobile_app` directory.

2.  Retrieve Flutter dependencies:

    ``` powershell
    flutter pub get
    ```

3.  Confirm that an Android Emulator is running:

    ``` powershell
    flutter devices
    ```

4.  For the Android Emulator, configure the API base URL as:

    ``` text
    http://10.0.2.2:8000
    ```

    This address routes emulator requests to the development computer's
    localhost. Do not use it for a physical Android device.

5.  Run the application:

    ``` powershell
    flutter run
    ```

## REST API endpoints

The backend exposes the following task-management endpoints:

  Method   Endpoint             Purpose
  -------- -------------------- ----------------------------
  GET      `/health`            Check backend availability
  GET      `/tasks`             Retrieve active tasks
  POST     `/tasks`             Create a task
  GET      `/tasks/{task_id}`   Retrieve a task by ID
  PUT      `/tasks/{task_id}`   Update a task
  DELETE   `/tasks/{task_id}`   Soft-delete a task

Interactive request and response details are available at `/docs` while
the backend is running.

## Offline operation and synchronization

When the device is offline, task changes are saved in SQLite. The local
synchronization queue records operations that still need to be processed
by the backend. When connectivity is restored, the connectivity listener
can trigger the synchronization service. Users can also request
synchronization manually.

After a successful upload, the local task's synchronization status is
updated to `synced`. Remote tasks can also be retrieved and stored in
the local database.

The implementation includes timestamp-based conflict handling. Conflict
behaviour should be interpreted according to the current synchronization
service implementation and verified with the project's test cases.

## Experimental evaluation

Two measurements were collected using five trials each in the
development environment.

### GET `/tasks` API response latency

The request was sent from the Windows development machine to the local
FastAPI backend using PowerShell. The measurement represents the
complete local HTTP request/response duration, including response
handling.

  Trial           Latency (ms)
  ------------- --------------
  1                      28.63
  2                      14.34
  3                      12.67
  4                      14.06
  5                      13.18
  **Mean**           **16.58**
  **Minimum**        **12.67**
  **Maximum**        **28.63**

### Offline-to-online synchronization execution duration

The synchronization duration was measured inside the Flutter
synchronization service using a stopwatch around `syncPendingTasks()`.
It includes the service's backend health check, pending-operation
processing and remote task retrieval. It does not include the time taken
by the operating system to detect restored connectivity before the
service starts.

  Trial           Duration (s)
  ------------- --------------
  1                      6.284
  2                      8.462
  3                     15.194
  4                      9.341
  5                      8.056
  **Mean**           **9.467**
  **Minimum**        **6.284**
  **Maximum**       **15.194**

These are development-environment measurements, not production-scale
benchmarks. Results may vary with device load, database size, network
conditions and backend response time.

## Testing summary

The project was functionally checked for:

-   Task creation, update, completion and deletion.
-   Manual synchronization.
-   Automatic synchronization after connectivity is restored.
-   Remote-to-local task retrieval.
-   Offline task creation and later synchronization to PostgreSQL.
-   Local synchronization status changes from `pending` to `synced`.
-   API endpoint responses through Swagger UI.

## Limitations and future improvements

-   Evaluation was conducted primarily using an Android Emulator;
    testing on a wider range of physical devices would strengthen the
    evaluation.
-   The quantitative evaluation currently focuses on API response
    latency and synchronization execution duration. Further work could
    measure CPU usage, memory consumption, network traffic and
    scalability.
-   Conflict handling could be extended with more advanced user-visible
    conflict resolution.
-   Future versions could add authentication, stronger API security,
    notifications and more comprehensive background synchronization.

## Project documentation

-   Project report: `docs/MCS4302_Smart_Task_Manager_Project_Report.pdf`
-   Presentation slides:
    `docs/MCS4302_Smart_Task_Manager_Presentation.pptx`

## YouTube Link
-  Part 1: https://youtu.be/JO0aWvF_XD8
-  Part 2: https://youtu.be/p9Za30vB_jw

## Author

**DLK Mendis**\
Student ID: **24440639**\
Module: **MCS4302 -- Mobile Computing**

## Version

The final assessed repository version is intended to be tagged:

``` text
v1.0-final
```

The tag should be created only after the final source code and
documentation have been reviewed and pushed to the registered private
GitHub repository.

## License

This repository is maintained as an academic project for the MCS4302
Mobile Computing module. No open-source license is granted unless one is
added explicitly.
