<div align="center">

# ⚡ AUGRAT Core
**Advanced Autonomous Code Generation & Vulnerability Injector**

<img src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=600&size=24&duration=3000&pause=1000&color=00FF99&center=true&vCenter=true&multiline=true&width=600&height=80&lines=Enterprise+Spring+Boot+Architecture;Real-Time+WebSocket+Code+Generation;JWT+Secured+Microservice+Ready" alt="Typing SVG" />

<br/>

[![Spring Boot](https://img.shields.io/badge/Spring_Boot-3.2-%236DB33F?style=for-the-badge&logo=spring-boot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Spring Security](https://img.shields.io/badge/Spring_Security-Auth-%236DB33F?style=for-the-badge&logo=springSecurity&logoColor=white)]()
[![Hibernate & JPA](https://img.shields.io/badge/Hibernate_JPA-ORM-%2359666C?style=for-the-badge&logo=hibernate&logoColor=white)]()
[![Flyway](https://img.shields.io/badge/Flyway-Migrations-%23CC0200?style=for-the-badge&logo=flyway&logoColor=white)]()
[![PostgreSQL Ready](https://img.shields.io/badge/PostgreSQL-Ready-%23336791?style=for-the-badge&logo=postgresql&logoColor=white)]()
[![WebSockets](https://img.shields.io/badge/WebSockets-STOMP-%23FFD700?style=for-the-badge&logo=Socket.io&logoColor=black)]()

*A Google/MNC-standard major project submission demonstrating deep mastery of robust backend engineering, asynchronous event processing, and real-time streaming.*

</div>

---

## 🏗️ System Architecture & Engineering

This project goes beyond a simple CRUD application. It is engineered with **MNC-level design principles**, specifically focusing on resilience, observability, and real-time interactive capabilities.

### 🔹 The Backend Core (Spring Boot)
1. **Modular Monolith Design:** Cleanly separated layers (Controllers, Services, Repositories, Configs) built to be easily split into Microservices.
2. **Stateless JWT Security:** Secured endpoints using custom `JwtFilters` and Role-Based Access Control (`ROLE_ADMIN`, `ROLE_USER`).
3. **Database Version Control:** Schema managed entirely via **Flyway Migrations**, ensuring database consistency across all environments.
4. **Real-time Engine:** Integrated **STOMP over WebSockets** architecture to stream asynchronous code-generation logs directly to the client in real-time, eliminating HTTP polling.
5. **Observability & Health:** Monitored using **Spring Actuator**, with fully documented interactive APIs via **Swagger (OpenAPI 3)**.

### 🔹 The Interactive Frontend (Flutter)
- Designed with high-end Glassmorphic/Neumorphic principles.
- Features an animated, live socket-connected mock terminal.
- Syntax-highlighted code exportation.

## 🚀 Quick Start

Ensure you have **Java 17+** and **Maven** installed.

```bash
# Clone the Core Engine
git clone https://github.com/nileshrathore/augrat-core.git

# Navigate to the directory
cd augrat-core

# Run the Spring Boot Backend
mvn spring-boot:run
```

The server will start on `http://localhost:8080`.

- **Swagger API Docs:** `http://localhost:8080/swagger-ui.html`
- **H2 DB Console:** `http://localhost:8080/h2-console`
- **Actuator Health:** `http://localhost:8080/actuator/health`

---

## 📈 Database Schema Structure

The application dynamically manages its persistence layer using Flyway.

- `users`: Tracks authenticated users and roles.
- `generation_jobs`: Tracks specific bug generation instances, timestamps, durations, and outputs, linked via Foreign Key to users.

<div align="center">
  <sub>Built with ❤️ by Nilesh Rathore</sub>
</div>
