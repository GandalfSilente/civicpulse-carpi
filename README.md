# CivicPulse Carpi — Piattaforma Smart City di Crowdsensing Urbano, Auto-Triage AI/NLP e Gestione Interventi Real-Time

> **Progetto Individuale (Tesina) di Tecnologie Web — AA 2026-2027**  
> **Autore:** Davide Olivieri  
> **Corso Integrato**: Intelligenza Artificiale e Tecnologie Web (6 CFU) — Docente: **Prof.ssa Laura Po**  
> **Università degli Studi di Modena e Reggio Emilia (UNIMORE)** — Dipartimento di Ingegneria "Enzo Ferrari" (DIEF)

---

## Indice
1. [Obiettivo del Progetto e Problema Risolto](#1-obiettivo-del-progetto-e-problema-risolto)
2. [Architettura del Sistema e Stack Tecnologico](#2-architettura-del-sistema-e-stack-tecnologico)
3. [Motivazione Critica delle Scelte Progettuali e Trade-off](#3-motivazione-critica-delle-scelte-progettuali-e-trade-off)
4. [Criterio "Sporcarsi le Mani" (Tecnologie Approfondite in Autonomia)](#4-criterio-sporcarsi-le-mani-tecnologie-approfondite-in-autonomia)
5. [Schema del Database Relazionale (SQLite3) e Funzionalità CRUD](#5-schema-del-database-relazionale-sqlite3-e-funzionalit-crud)
6. [Documentazione Servizi RESTful API](#6-documentazione-servizi-restful-api)
7. [Struttura del Repository, Avvio Rapido e Test Automatici](#7-struttura-del-repository-avvio-rapido-e-test-automatici)
8. [Dichiarazione uso di AI (Template Ufficiale Specifiche AA 2026-27)](#8-dichiarazione-uso-di-ai)

---

## 1. Obiettivo del Progetto e Problema Risolto

Nella gestione della manutenzione urbana (comuni, campus universitari, reti civiche), le segnalazioni dei cittadini relative a **buche stradali, guasti all'illuminazione pubblica, alberi pericolanti, caditoie ostruite o barriere architettoniche** soffrono tradizionalmente di quattro criticità strutturali:
1. **Frammentazione e assenza di georeferenziazione precisa**: segnalazioni inviate via email o telefono prive di coordinate GPS esatte;
2. **Collo di bottiglia nel triage manuale**: gli operatori devono leggere manualmente ogni testo per stabilire gravità, priorità, tempi di intervento (SLA) e squadra tecnica competente;
3. **Mancata correlazione con il meteo esterno**: interventi come la posa di asfalto a caldo o le potature in quota con cestello vengono programmati senza verificare le condizioni di pioggia o vento sul posto;
4. **Assenza di trasparenza in tempo reale**: il cittadino non riceve riscontri immediati sullo stato di avanzamento dei lavori.

**CivicPulse Carpi** risolve questo problema reale fornendo un'applicazione web dinamica, interattiva e multi-ruolo (**Cittadino**, **Operatore Tecnico**, **Amministratore Centrale**) che integra **Crowdsensing georeferenziato**, **Auto-Triage basato su NLP/AI**, **correlazione meteo live** e **aggiornamenti Real-Time via Server-Sent Events (SSE)**.

---

## 2. Architettura del Sistema e Stack Tecnologico

L'applicazione adotta un'architettura **Client-Server Multi-Tier ibrida** (Server-Side Rendering con **Jinja2** per le viste documentali/SEO + Single Page Application in **React 19** per l'operatività Kanban ad alta interattività), disaccoppiata tramite un livello di **API RESTful JSON**.

```mermaid
flowchart TB
    subgraph Client["Frontend Browser - codice/frontend/"]
        UI["8 Viste: Home Mappa, Dettaglio, Form AI, Dashboard, Kanban React 19, Login, Admin, Operatore"]
        SW["Service Worker PWA - sw.js stale-while-revalidate"]
    end

    subgraph Server["Backend Flask 3 - codice/backend/"]
        SSR["Controller Jinja2 SSR - app.py"]
        REST["API RESTful JSON - /api/..."]
        SSE["Broker Real-Time SSE - /api/stream"]
        AI["Motore NLP Rule-Based - ai_engine.py"]
        DAL["Data Access Layer - database.py"]
    end

    subgraph Storage["Persistenza - codice/database/"]
        DB[("SQLite3 - civicpulse.db")]
    end

    subgraph External["Servizi Esterni e Sensori"]
        OSM["OpenStreetMap e Nominatim"]
        METEO["Open-Meteo REST API"]
        GPS["HTML5 Geolocation"]
    end

    UI -->|HTTP GET/POST| SSR
    UI -->|Fetch JSON| REST
    SSE -->|Push SSE| UI
    UI --- SW
    REST --> AI
    SSR --> DAL
    REST --> DAL
    DAL -->|SQL Parametrizzato| DB
    UI --> OSM
    UI --> GPS
    REST -->|Previsioni Carpi e Fallback| METEO
```

### Stack Tecnologico Adottato
- **Backend**: Python 3.12, **Flask 3.1** (`Flask`, `jsonify`, `request`, `session`, `Response` streaming).
- **Database**: **SQLite3** relazionale (`sqlite3` nativo con `PRAGMA foreign_keys = ON`, vincoli `CHECK`, cascata `ON DELETE CASCADE` e indici B-Tree).
- **Frontend**:
  - **HTML5 Semantico** (`<header>`, `<nav>`, `<main>`, `<section>`, `<article>`, `<aside>`, `<footer>`), **HTML5 Drag & Drop API** nativo e accessibilità (ARIA, skip-link, contrasto WCAG AA).
  - **CSS3 Moderno**: Custom Properties (`:root`), Flexbox, CSS Grid, Bootstrap 5.3, Font Awesome 6.5, Google Fonts (`Inter` & `Poppins`).
  - **JavaScript ES6+ Vanilla**: Manipolazione DOM sicura (`createElement` / `textContent` anti-XSS), event listener disaccoppiati (zero handler inline HTML, Principio dei Tre Layer), Fetch API asincrona, EventSource unico con CustomEvent (`civicpulse:sse`) e chiusura su `pagehide`, Service Worker API (`stale-while-revalidate` sugli asset `/static/`), HTML5 Geolocation.
  - **React 19**: Modulo SPA dedicato (`/kanban`) con Hooks `useState`, `useEffect` e Drag & Drop nativo tra colonne operative tramite API REST.
  - **SEO tecnica & GEO**: `<title>` e meta description per pagina, `rel="canonical"`, Open Graph/Twitter Card, dati strutturati JSON-LD (`schema.org/WebApplication`), `robots.txt`, `sitemap.xml` dinamica, `llms.txt` e header di sicurezza (`X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `Cache-Control: no-store` sulle viste HTML).

---

## 3. Motivazione Critica delle Scelte Progettuali e Trade-off

Come richiesto dai criteri di valutazione, ogni scelta architetturale è stata guidata dall'analisi dei **trade-off ingegneristici**:

| Scelta Progettuale | Alternativa Valutata | Motivazione Tecnica e Trade-off |
| :--- | :--- | :--- |
| **Architettura Ibrida (Jinja2 SSR + React 19 SPA)** | Solo SSR tradizionale *oppure* Solo SPA monolitica | Le pagine di catalogo, dettaglio, console Admin/Operatore e login beneficiano del **Server-Side Rendering (Jinja2)** per immediatezza; la **Kanban Board operativa (`/kanban`)** richiede continui filtri client-side e cambi di stato/Drag & Drop istantanei senza refresh, gestiti in **React 19 (`useState`/`useEffect`)**. |
| **Database Relazionale SQLite3 (vs File CSV/JSON o MySQL esterno)** | File CSV/JSON *oppure* Server PostgreSQL/MySQL separato | A differenza dei file CSV (soggetti a race condition e privi di integrità referenziale), **SQLite3** garantisce transazioni **ACID**, chiavi esterne (`FOREIGN KEY`) e calcolo dinamico dei blocchi operativi (`1 solo incarico attivo per squadra`), mantenendo **portabilità zero-config** in un singolo file (`codice/database/civicpulse.db`). |
| **Server-Sent Events (SSE) su Canale Unico (`civicpulse:sse`)** | Short Polling HTTP *oppure* WebSockets bidirezionali *oppure* SSE multipli per pagina | Per le notifiche dal server ai browser il flusso è **unidirezionale**. Usiamo un **solo `EventSource("/api/stream")` globale per tab** (con chiusura pulita su `pagehide` e propagazione interna tramite `CustomEvent`) per non saturare il limite dei 6 socket HTTP/1.1 del browser e auto-aggiornare PC e smartphone in tempo reale. |
| **Motore AI/NLP Simbolico Deterministico (`ai_engine.py`)** | Dipendenza esclusiva da API LLM cloud a pagamento (ChatGPT/Gemini) | In un sistema critico cittadino il triage non deve bloccarsi se manca internet o una chiave API. Un **motore NLP Rule-Based con pesatura lessicale (`+3` titolo, `+2` descrizione) e Regex di criticità** calcola urgenza (0-100), SLA e *Explainable AI* con latenza $< 5\text{ ms}$, determinismo e trasparenza al 100%. |
| **React 19 via CDN + Babel Standalone, senza build step** | Bundler (Vite/webpack) con `npm install` e JSX transpilato in fase di build | React serve solo alla vista `/kanban`, quindi è caricato da CDN (`react@19.0.0` + Babel Standalone) in `kanban_react.html`: il progetto resta **avviabile con il solo Python** tramite `avvia_progetto.sh`, senza Node/npm sulla macchina d'esame e senza artefatti di build da tenere allineati al codice. Il prezzo è che il JSX viene compilato **nel browser** al primo caricamento (qualche decimo di secondo) e che il bundle non è minificato né tree-shaken; per un prodotto reale servirebbe un build step. |
| **Accesso dati con `sqlite3` nativo + SQL esplicito** | Flask-SQLAlchemy ORM (come nei laboratori), file JSON/CSV | Lo schema è piccolo e stabile (5 tabelle), quindi l'ORM non porta un vantaggio reale: con `sqlite3` nativo le query restano leggibili in sede d'esame (`JOIN`, indici, vincoli), non serve una dipendenza in più e non ci sono migrazioni automatiche da configurare. Il prezzo è che ogni query va scritta a mano, che i modelli non sono tipizzati e che una futura modifica allo schema richiede una migrazione manuale. |
| **Nessun React Router** | React Router (laboratorio 11–12) con più rotte client-side | La SPA React copre una sola vista operativa (`/kanban`), mentre catalogo, dettaglio, form e console sono pagine SSR con URL propri: il routing resta su Flask, quindi React Router aggiungerebbe una dipendenza e un secondo livello di navigazione senza benefici. Il prezzo è che la Kanban non ha deep link interni né una history client-side propria. |

### Limiti noti e trade-off

- **Auto-triage NLP**: usa parole chiave e regole deterministiche, non un modello addestrato; è spiegabile e funziona offline, ma può sbagliare con negazioni, sinonimi o contesti non previsti. Un'evoluzione richiederebbe un dataset etichettato e una valutazione misurabile.
- **Geofencing**: il backend controlla una bounding box rettangolare, non il confine amministrativo esatto di Carpi; può quindi accettare coordinate esterne al Comune che ricadono nel rettangolo. Per una validazione precisa servirebbe un poligono GIS ufficiale.
- **SSE**: le code dei client sono in memoria nel singolo processo Flask; è adeguato alla demo a processo singolo, ma non sincronizza più worker e non conserva eventi dopo un riavvio. Per scalare servirebbe un broker condiviso.
- **Configurazione del server di sviluppo**: `codice/backend/app.py` avvia Flask su `host="0.0.0.0"` con debugger disattivato di default (`FLASK_DEBUG=0`, attivabile con `FLASK_DEBUG=1` se necessario in sviluppo). Per un deploy in produzione servirebbe comunque un server WSGI (es. gunicorn/waitress) e un bind esplicito. Inoltre `codice/avvia_progetto.sh` stampa `http://127.0.0.1:5000` per aprire l'app in locale.

---

## 4. Criterio "Sporcarsi le Mani" (Tecnologie Approfondite in Autonomia)

Per soddisfare pienamente il secondo criterio di valutazione (**fino a 3 punti su 10 per l'approfondimento autonomo di moduli non spiegati a lezione**), sono stati progettati e integrati moduli avanzati autonomi (distinti dall'applicazione estesa di tecniche introdotte a lezione):

1. **Motore AI/NLP Simbolico di Auto-Triage & Explainable AI (`codice/backend/ai_engine.py` + `POST /api/ai/analyze`)**:
   - Mentre l'utente digita titolo e descrizione nel form (`/report/new`), uno script JS con *debounce* (350 ms) interroga `/api/ai/analyze`.
   - Il motore NLP pesa i termini chiave del dominio urbano (`+3` titolo, `+2` descrizione), applica pattern Regex di pericolo (*cavo scoperto `+35`*, *voragine `+30`*, *scuola/policlinico `+18`*), calcola l'**Indice di Urgenza (15–98)**, scala lo **SLA in ore**, suggerisce la **Squadra** e genera una spiegazione testuale (*Explainable AI*).
2. **Comunicazione Real-Time con Server-Sent Events (`GET /api/stream` + `EventSource` unico)** & **Drag & Drop Operativo**:
   - Ogni creazione (anche da telefono), assegnazione squadra, cambio disponibilità operatore o completamento lavoro scatena un broadcast SSE che aggiorna live tutte le schermate con Toast Bootstrap e sincronizzazione automatica della Home (`#carpi-map`).
   - **Drag & Drop nativo HTML5** sia nella **Kanban React (`/kanban`)** sia nella **Centrale Smistamento Admin (`/admin/teams`)** per trascinare i compiti APERTI sulle squadre disponibili con aggiornamento DOM istantaneo.
3. **Cartografia Interattiva OpenStreetMap / Leaflet.js, Geofencing Comune di Carpi, Reverse Geocoding Nominatim & GPS HTML5**:
   - Mappa cittadina bloccata sul **Comune di Carpi** (`maxBounds`, `minZoom: 12`) e controllo server-side su `Lat 44.7250–44.8450, Lon 10.8150–10.9550` per escludere comuni limitrofi.
   - **Reverse Geocoding Automatico (`GET /api/geocode/reverse`) e *"Usa Posizione Attuale"***: cliccando la mappa o premendo il tasto GPS (`navigator.geolocation`) si autocompilano **Indirizzo**, **Quartiere** e coordinate.
4. **Integrazione API Esterna Meteo (`Open-Meteo API` + `GET /api/weather`)**:
   - Connessione live alle previsioni meteo di Carpi con caching (10 min), pre-riscaldamento asincrono all'avvio, classificazione codici WMO, allerte combinate pioggia/vento e fallback resiliente offline per la valutazione di sicurezza dei cantieri esterni.
5. **Hardening Upload (*Magic Bytes*), Data Visualization (`Chart.js`), Open Data & PWA avanzata (`sw.js` `v3.0`)**:
   - Verifica dei *magic bytes* reali PNG/JPEG/WEBP lato server con blocco SVG/GIF, dashboard direzionale con 3 grafici `Chart.js`, esportazione Open Data **CSV**/**JSON** e caching *stale-while-revalidate* nel Service Worker su `/static/` con bypass per API/SSE (estendendo `manifest.json` e registrazione SW introdotti a lezione).
6. **Applicazione estesa SEO Tecnica, GEO & Security Headers *(da Lezione 15)***:
   - Applicazione sistematica dei principi di Lezione 15: `rel="canonical"`, Open Graph/Twitter Card, JSON-LD `schema.org/WebApplication`, `robots.txt` e `sitemap.xml` dinamica (con segnalazioni aperte), `llms.txt` per i motori generativi e header HTTP di sicurezza (`Cache-Control: no-store` sulle viste HTML, `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`).

---

## 5. Schema del Database Relazionale (SQLite3) e Funzionalità CRUD

Il database `codice/database/civicpulse.db` (definito in [`codice/database/schema.sql`](codice/database/schema.sql)) comprende **5 tabelle relazionali** con integrità referenziale attiva (`PRAGMA foreign_keys = ON`):

- **`teams`**: Squadre tecniche del Comune di Carpi con stato operativo in tempo reale (`is_available`, `unavailability_reason`, `unavailable_until`). Ogni squadra può seguire **1 solo incarico attivo alla volta** (`status IN ('in_lavorazione', 'sospesa_meteo')`).
- **`users`**: Utenti registrati con ruoli RBAC (`citizen`, `operator`, `admin`), associazione a `team_id`, password hashate con `PBKDF2-SHA256` (`werkzeug.security`) e punteggio di reputazione civica.
- **`reports`** *(Entità CRUD Primaria)*: Segnalazioni urbane georeferenziate con codice univoco (`CPC-2026-XXX`), coordinate GPS, stato, priorità, punteggio urgenza AI, SLA stimato, sensibilità meteo e chiavi esterne verso `users` e `teams`.
- **`comments`** *(Entità CRUD Secondaria)*: Diario operativo e commenti cittadini collegati in cascata (`ON DELETE CASCADE`) a ciascuna segnalazione.
- **`report_upvotes`**: Tracciamento delle conferme civiche (*crowdsensing validation*), una riga per utente; le segnalazioni demo hanno il contatore `upvotes` pari alle righe effettivamente registrate.

### Diagramma ER

Il diagramma riassume le relazioni definite in [`codice/database/schema.sql`](codice/database/schema.sql); `report_upvotes` usa una chiave primaria composta da `report_id` e `user_id`.

```mermaid
erDiagram
    TEAMS o|--o{ USERS : associates
    USERS ||--o{ REPORTS : authors
    TEAMS o|--o{ REPORTS : assigned_to
    REPORTS ||--o{ COMMENTS : contains
    USERS ||--o{ COMMENTS : writes
    REPORTS ||--o{ REPORT_UPVOTES : receives
    USERS ||--o{ REPORT_UPVOTES : casts

    TEAMS {
        int id PK
    }
    USERS {
        int id PK
        int team_id FK
    }
    REPORTS {
        int id PK
        int author_id FK
        int assigned_team_id FK
    }
    COMMENTS {
        int id PK
        int report_id FK
        int user_id FK
    }
    REPORT_UPVOTES {
        int report_id PK, FK
        int user_id PK, FK
    }
```

### Mappatura Completa delle Operazioni CRUD
| Operazione | Entità `reports` (Segnalazioni) | Entità `comments` (Note & Diario Operativo) | Entità `teams` (Squadre Operative) |
| :--- | :--- | :--- | :--- |
| **CREATE** | Form `/report/new` + API `POST /api/reports` | Form in `/report/<id>` + API `POST /api/reports/<id>/comments` | Modale Admin `/admin/teams` + API `POST /api/teams` |
| **READ** | Catalogo `/`, Mappa, Dettaglio `/report/<id>`, Kanban `/kanban`, Dashboard `/dashboard`, API `GET /api/reports` | Timeline in `/report/<id>` + API `GET /api/reports/<id>` | Griglia Admin `/admin/teams`, Console Operatore `/operator/availability`, API `GET /api/teams` |
| **UPDATE** | Form `/report/<id>/edit`, Pannello Operatore, Kanban React (Drag & Drop), Smistamento Admin `/admin/teams` (Drag & Drop), API `PUT /api/reports/<id>`, `POST /api/reports/<id>/status` e `POST /api/admin/assign-report` | Modifica inline in `/report/<id>` + API `PUT /api/comments/<id>` | Console Operatore `/operator/availability` + API `POST /api/teams/<id>/availability` |
| **DELETE** | Pulsante Elimina `/report/<id>/delete` + API `DELETE /api/reports/<id>` *(Riservato Admin)* | Pulsante Elimina in `/report/<id>` + API `DELETE /api/comments/<id>/delete` | — |

### Sicurezza Applicativa, Modello RBAC & Gestione Squadre (*Single-Active-Job Lock*)

L'applicazione implementa un modello rigoroso di **Role-Based Access Control (RBAC)** a difesa dell'integrità dei dati civici e operativi:

| Ruolo Utente | Profilo Demo | Viste & Azioni Principali | Permessi sulle Segnalazioni | Gestione Stato & Squadre |
| :--- | :--- | :--- | :--- | :--- |
| **Cittadino (`citizen`)** | `cittadino` / `cittadino123` | Home Mappa, Dettaglio, Form `/report/new` (AI + GPS) | Invio nuove pratiche, upvote crowdsensing, modifica *solo proprie pratiche* e *propri commenti*. **Eliminazione NEGATA**. | Sola consultazione (pannello stato protetto da lucchetto). |
| **Operatore Tecnico (`operator`)** | `operatore` / `operatore123` | **Console Disponibilità Squadra (`/operator/availability`)**, Kanban React (Drag & Drop) | Presa in carico, cambio stato lavori, completamento rapido (**Segna Lavoro Completato**), **Note Tecniche Ufficiali** con badge blu. **Eliminazione NEGATA**. | Può impostare Disponibile / Non Disponibile (con motivo e orario) **solo per la propria squadra associata** (`HTTP 403` su altre squadre); riassegnazione squadra sulle pratiche riservata ad Admin (`HTTP 403`). |
| **Amministratore (`admin`)** | `admin` / `admin123` | **Centrale Smistamento Drag & Drop & Registra Squadre (`/admin/teams`)**, Control Room `/dashboard` | Controllo completo, moderazione commenti e **ELIMINAZIONE DEFINITIVA PRATICHE** (unica figura autorizzata). | Registra nuove squadre comunali e assegna i compiti **APERTI** alle squadre disponibili tramite **Drag & Drop** (avviandoli `in_lavorazione`). |

> **Regole di Sicurezza & Logica Operativa Server-Side**:
> - **Eliminazione Pratiche Riservata ad Admin**: `POST /report/<id>/delete` e `DELETE /api/reports/<id>` bloccano utenti non loggati (**HTTP `401`**) e utenti cittadini/operatori (**HTTP `403`**). Lato frontend, il pulsante *"Elimina"* compare solo se `current_user.role == 'admin'`.
> - **Vincolo 1 Solo Incarico Attivo per Squadra (*Single-Active-Job Lock*)**: quando una squadra riceve un incarico (stato `in_lavorazione` o `sospesa_meteo`), risulta **automaticamente `AL MOMENTO INDISPONIBILE`** (riquadro rosso evidente in `/admin/teams`, drop bloccato lato UI e rifiuto **HTTP `400`** lato API su `/api/admin/assign-report` e `/api/reports/<id>/status`). L'operatore non può rimettere la squadra disponibile finché non completa il lavoro (`risolta`/`chiusa`); al completamento, la squadra si sblocca e torna disponibile in automatico con notifica **SSE** verso l'Admin.
> - **Geofencing Comune di Carpi**: mappa Leaflet (`maxBounds` + `maxBoundsViscosity: 1.0` + `minZoom: 12`) e backend (`validate_report_payload` e `reverse_geocode_carpi`) vincolati al perimetro di Carpi (`Lat 44.7250–44.8450`, `Lon 10.8150–10.9550`), con rifiuto **HTTP `400`** fuori comune.

## 6. Documentazione Servizi RESTful API

| Metodo HTTP | Endpoint | Descrizione Funzionale | Formato Risposta |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/reports` | Elenco segnalazioni con filtri query (`search`, `category`, `status`, `priority`, `quartiere`, `sort_by`) | `application/json` |
| `POST` | `/api/reports` | Creazione nuova segnalazione con calcolo automatico AI Triage | `application/json` (`201 Created`) |
| `GET` | `/api/reports/<id>` | Dettaglio singola segnalazione inclusi metadati squadra e array `comments` | `application/json` |
| `PUT` | `/api/reports/<id>` | Aggiornamento completo di una segnalazione esistente e ricalcolo AI *(Autore: dati base; Operatore: stato/priorità; Admin: anche squadra — 401/403)* | `application/json` |
| `POST` / `PATCH` | `/api/reports/<id>/status` | Cambio stato operativo (incluso **Segna Lavoro Completato** -> `risolta`) con verifica 1-incarico-per-squadra *(Operatore/Admin; cambio squadra solo Admin: 401/403)* | `application/json` |
| `DELETE` | `/api/reports/<id>` | Eliminazione definitiva della segnalazione e dei commenti associati *(Solo Admin: 401/403)* | `application/json` |
| `GET` | `/api/teams` | Elenco squadre con stato disponibilità effettiva (`is_available`, `is_busy`, `busy_report`) | `application/json` |
| `POST` | `/api/teams` | Registrazione nuova squadra comunale *(Solo Admin)* + notifica SSE | `application/json` (`201 Created`) |
| `POST` | `/api/teams/<id>/availability` | Imposta disponibilità/indisponibilità della propria squadra con motivazione e fascia oraria *(Solo Operatore associato)* | `application/json` |
| `POST` | `/api/admin/assign-report` | Assegnazione Drag & Drop di un compito `APERTA` a squadra disponibile con passaggio automatico a `in_lavorazione` *(Solo Admin)* | `application/json` |
| `POST` | `/api/reports/<id>/upvote` | Aggiunge o rimuove la conferma civica dell'utente (*toggle crowdsensing*: una sola conferma per utente) | `application/json` |
| `POST` | `/api/reports/<id>/comments` | Inserimento nuovo commento o nota tecnica ufficiale | `application/json` (`201 Created`) |
| `PUT` / `POST` | `/api/comments/<id>` | Modifica commento *(Autore o Admin)* | `application/json` |
| `POST` / `DELETE` | `/api/comments/<id>/delete` | Eliminazione commento *(Autore o Admin)* | `application/json` |
| `POST` | `/api/ai/analyze` | **Auto-Triage AI/NLP Rule-Based**: categoria, urgenza 15-98, SLA, squadra e spiegazione | `application/json` |
| `GET` | `/api/geocode/reverse` | **Reverse Geocoding + Geofencing Carpi**: converte `(lat, lon)` nella via e quartiere di Carpi (`400` se fuori comune) | `application/json` |
| `GET` | `/api/analytics` | KPI aggregati, statistiche per grafici Chart.js e stato squadre | `application/json` |
| `GET` | `/api/weather` | Meteo live su Carpi (Open-Meteo API con pre-caricamento all'avvio) e indice operatività cantieri | `application/json` |
| `GET` | `/api/stream` | Canale unico **Server-Sent Events (SSE)** per notifiche push e sincronizzazione live PC-Mobile | `text/event-stream` |
| `GET` | `/api/export/csv` / `json` | Esportazione Open Data in formato CSV compatibile Excel e JSON | `text/csv` / `json` |

### Rotte Tecniche (SEO/GEO, PWA e Diagnostica)

Queste rotte non sono API JSON, ma fanno parte dell'architettura web e sono verificate dalla suite di test.

| Metodo HTTP | Endpoint | Descrizione Funzionale | Formato Risposta |
| :--- | :--- | :--- | :--- |
| `GET` | `/robots.txt` | Regole per i crawler, con esclusione di `/api/`, `/admin/` e `/operator/` e riferimento alla sitemap | `text/plain` |
| `GET` | `/sitemap.xml` | Sitemap dinamica: pagine pubbliche e segnalazioni non ancora chiuse | `application/xml` |
| `GET` | `/llms.txt` | Mappa del progetto per i motori generativi (GEO) | `text/plain` |
| `GET` | `/sw.js` | Service Worker PWA servito dalla root per lo scope globale `/` | `application/javascript` |

---

## 7. Struttura del Repository, Avvio Rapido e Test Automatici

### Struttura Pulita della Cartella
- **`codice/backend/`**: logica di business, API REST, broker SSE, motore NLP e Data Access Layer ([`app.py`](codice/backend/app.py), [`database.py`](codice/backend/database.py), [`ai_engine.py`](codice/backend/ai_engine.py)).
- **`codice/frontend/`**: viste SSR Jinja2 e SPA React ([`templates/`](codice/frontend/templates/)) e asset statici CSS, JS, PWA e upload ([`static/`](codice/frontend/static/)).
- **`codice/database/`**: schema relazionale [`schema.sql`](codice/database/schema.sql) e database SQLite generato localmente.
- **`codice/tests/`**: suite end-to-end [`test_app.py`](codice/tests/test_app.py), affiancata in [`codice/`](codice/) dagli script [`avvia_progetto.sh`](codice/avvia_progetto.sh) (Linux/macOS), [`avvia_progetto.bat`](codice/avvia_progetto.bat) (Windows 11) e da [`requirements.txt`](codice/requirements.txt).
- **`presentazione/`**: lucidi PPTX/PDF richiesti per la discussione.
- La guida orale e gli esempi personali per la demo sono conservati localmente in `guida-orale/` e non vengono pubblicati nel repository.

### Installazione e avvio (Linux/macOS)

**Requisiti:** Python 3.10 o superiore, Bash e una connessione Internet al primo avvio, necessaria per installare le dipendenze.

#### Dalla cartella del progetto già presente sul computer

Apri un terminale nella cartella principale del progetto ed esegui:

```bash
cd codice
./avvia_progetto.sh
```

Se `codice/.venv` non esiste, lo script lo crea e installa i pacchetti da `codice/requirements.txt`; poi avvia il server. Nei successivi avvii basta ripetere `cd codice && ./avvia_progetto.sh`. Apri quindi <http://127.0.0.1:5000>; per fermare il server premi `Ctrl+C` nel terminale.

Al primo avvio il database SQLite3 viene creato automaticamente da `codice/database/schema.sql` e popolato con squadre, utenti demo e segnalazioni di esempio; il file `civicpulse.db` è escluso dal repository perché è un artefatto locale.

Per mantenere valide le sessioni tra riavvii, configura `CIVICPULSE_SECRET` con una chiave segreta personale prima di avviare l'app. Se non è impostata, l'app genera una chiave casuale a ogni avvio.

#### Da GitHub

Clona il repository, entra nella cartella `codice` e avvia lo stesso script:

```bash
git clone https://github.com/GandalfSilente/civicpulse-carpi.git
cd civicpulse-carpi/codice
./avvia_progetto.sh
```

### Installazione e avvio (Windows 11)

**Requisiti:** Python 3.10+ installato (con l'opzione *"Add python.exe to PATH"* attiva) e connessione Internet al primo avvio.

- **Avvio rapido**: entra nella cartella `codice` e fai doppio clic su **`avvia_progetto.bat`** (crea `.venv`, installa `requirements.txt` al primo avvio e avvia il server su <http://127.0.0.1:5000>).
- **Da PowerShell**:
```powershell
git clone https://github.com/GandalfSilente/civicpulse-carpi.git
cd civicpulse-carpi\codice
.\avvia_progetto.bat
```
*(In alternativa, manualmente: `python -m venv .venv`, `.\.venv\Scripts\Activate.ps1`, `pip install -r requirements.txt`, `python backend\app.py`.)*

### Credenziali Demo Preconfigurate (Accessibili anche con 1 clic dalla pagina `/login`)
| Ruolo | Username | Password | Permessi e Schermate Dedicate |
| :--- | :--- | :--- | :--- |
| **Amministratore Centrale** | `admin` | `admin123` | **Smistamento Drag & Drop & Registra Squadre (`/admin/teams`)**, Control Room, Kanban React, Eliminazione Pratiche |
| **Operatore Tecnico Comunale** | `operatore` | `operatore123` | **Console Disponibilità Propria Squadra (`/operator/availability`)**, **Segna Lavoro Completato**, Note Tecniche Ufficiali, Kanban React |
| **Cittadino / Studente UNIMORE** | `cittadino` | `cittadino123` | Invio segnalazioni con AI + GPS, Upvote crowdsensing, Commenti, Modifica proprie pratiche |

### Esecuzione della Suite di Test Automatici (`pytest`)
Per verificare tutte le 8 viste, il ciclo CRUD completo, la sicurezza RBAC (401/403), il Geofencing su Carpi, l'AI/NLP, il flusso smistamento squadre (1 incarico alla volta) e le rotte SEO/GEO con i relativi header:
```bash
cd codice
.venv/bin/pytest -v tests/test_app.py
```

---

## 8. Dichiarazione uso di AI

Si dichiara che per la realizzazione del presente progetto software ci si è avvalsi dell'ausilio dei seguenti strumenti di Intelligenza Artificiale Generativa:
- **Google Antigravity**: utilizzato come supporto nella scrittura del codice e della documentazione.
- **Claude (Codebuff)**: utilizzato come supporto nella scrittura del codice e della documentazione.
- **Gemini**: utilizzato per chiarire il funzionamento di alcune parti di codice e per la revisione della documentazione.

L'idea e la concezione di *CivicPulse Carpi* sono state definite dall'autore, che ha guidato il progetto e ne ha validato le scelte con il supporto degli strumenti sopra elencati. L'architettura del software, il modello RBAC, lo schema del database relazionale e la logica del motore di triage NLP sono stati progettati, discussi e verificati dall'autore.
Gli strumenti di AI sono stati impiegati come supporto operativo alla scrittura e alla revisione del codice e della documentazione, mentre la comprensione e la verifica del funzionamento del progetto restano dell'autore.
L'autore ha riletto e verificato personalmente il codice e il funzionamento del progetto, anche avvalendosi degli strumenti sopra elencati per chiarirne alcune parti, e dichiara di essere in grado di spiegarne il funzionamento durante la discussione orale, assumendosi la piena e personale responsabilità del progetto presentato.

### Dichiarazione di provenienza del progetto
Il presente progetto è stato sviluppato **ex novo** per la tesina di Tecnologie Web AA 2026-2027: non deriva da progetti realizzati in precedenza in altre materie o in altri ambiti e non riutilizza codice o idee da essi. Tutti i componenti (backend Flask, persistenza SQLite, viste Jinja2/React, motore NLP, integrazioni esterne e documentazione) sono stati realizzati specificamente per CivicPulse Carpi.

