# 🚀 Guía de Ejecución - SyMTickets CCTV

## Servicios Necesarios

Para ejecutar la aplicación completa, necesitas 3 servicios corriendo:

### 1. **Servidor Go (Backend API)** - Puerto 8081

```bash
cd cctv_server
./dev.sh
```

**Endpoints:**

- API: <http://127.0.0.1:8081/api/v1>
- Swagger: <http://127.0.0.1:8081/swagger/index.html>
- Health: <http://127.0.0.1:8081/health>

---

### 2. **PocketBase (Almacenamiento de imágenes)** - Puerto 8090

```bash
./scripts/start_pocketbase.sh
```

**Endpoints:**

- Admin UI: <http://127.0.0.1:8090/_/>
- API: <http://127.0.0.1:8090/api/>

**Credenciales Admin:**

- Email: `admin@symtickets.com`
- Password: `symtickets2026`

**Propósito:**

- Almacenamiento de logos de tenants
- Almacenamiento de avatares de usuarios

---

### 3. **Flutter Web (Frontend)** - Puerto variable

```bash
cd webcctv_frontend
flutter run -d chrome
```

**Configuración:**

- Apunta a: <http://127.0.0.1:8081/api/v1>

---

## 🔄 Orden de Inicio Recomendado

1. **Primero**: Inicia PocketBase

   ```bash
   ./scripts/start_pocketbase.sh
   ```

2. **Segundo**: Inicia el servidor Go

   ```bash
   cd cctv_server && ./dev.sh
   ```

3. **Tercero**: Inicia Flutter Web

   ```bash
   cd webcctv_frontend && flutter run -d chrome
   ```

---

## ✅ Verificación de Servicios

### Verificar PocketBase (Puerto 8090)

```bash
curl http://127.0.0.1:8090/api/health
lsof -i :8090
```

### Verificar Servidor Go (Puerto 8081)

```bash
curl http://127.0.0.1:8081/health
lsof -i :8081
```

### Verificar todos los puertos

```bash
lsof -i :8081  # Go Server
lsof -i :8090  # PocketBase
lsof -i :5433  # PostgreSQL
```

---

## 🛑 Detener Servicios

Para detener cada servicio, usa `Ctrl+C` en su terminal correspondiente.

---

## 📝 Notas Importantes

- **Puerto 8080**: Reservado para el servidor de `hospitalvelocity`
- **Puerto 8081**: Servidor Go de SyMTickets CCTV
- **Puerto 8090**: PocketBase para imágenes
- **Puerto 5433**: PostgreSQL (si está en Docker)

---

## 🔧 Troubleshooting

### PocketBase no inicia

```bash
# Verificar que el binario existe
ls -la cctv_server/pocketbase/pocketbase

# Dar permisos de ejecución
chmod +x cctv_server/pocketbase/pocketbase
```

### Puerto ocupado

```bash
# Ver qué proceso usa el puerto
lsof -i :8090
lsof -i :8081

# Matar proceso si es necesario
kill -9 <PID>
```

### Servidor Go no conecta a PocketBase

Verifica que PocketBase esté corriendo primero y que las credenciales en `.env`
sean correctas:

```ini
POCKETBASE_URL=http://127.0.0.1:8090
POCKETBASE_ADMIN_EMAIL=admin@symtickets.com
POCKETBASE_ADMIN_PASSWORD=symtickets2026
```
