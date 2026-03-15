# Guía de Despliegue - SymTickets CCTV

## 📋 Requisitos Previos

- Docker y Docker Compose instalados
- Acceso a servidor en la nube (SSH)
- Base de datos PostgreSQL (o usar container)
- Variables de entorno configuradas
- Dominio configurado (opcional pero recomendado)

---

## 🚀 Despliegue en Producción

### 1. Preparar Servidor

#### Instalar Docker

```bash
# Instalar Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Agregar usuario al grupo docker
sudo usermod -aG docker $USER

# Instalar Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verificar instalación
docker --version
docker-compose --version
```

#### Configurar Firewall

```bash
# Permitir puertos necesarios
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 443/tcp   # HTTPS
sudo ufw allow 8080/tcp  # Backend API (o usar reverse proxy)
sudo ufw enable
```

### 2. Clonar Repositorio

```bash
# En el servidor
cd /opt
git clone <repository-url> symtickets-backend
cd symtickets-backend
```

### 3. Configurar Variables de Entorno

```bash
# Copiar archivo de ejemplo
cp .env.production.example .env

# Generar secretos seguros
./scripts/generate-secrets.sh

# Editar .env con valores de producción
nano .env
```

**Valores importantes a configurar:**
- `DB_HOST`, `DB_USER`, `DB_PASSWORD` - Credenciales de base de datos
- `JWT_SECRET` - Secret seguro (usar generate-secrets.sh)
- `CORS_ALLOWED_ORIGINS` - Solo dominios de producción
- `ENVIRONMENT=production`
- `GIN_MODE=release`

### 4. Construir y Desplegar

```bash
# Construir imagen
./scripts/build-production.sh latest

# O usar docker-compose
docker-compose -f docker-compose.prod.yml build

# Iniciar servicios
docker-compose -f docker-compose.prod.yml up -d

# Verificar logs
docker-compose -f docker-compose.prod.yml logs -f backend
```

### 5. Ejecutar Migraciones

```bash
# Ejecutar migraciones
docker-compose -f docker-compose.prod.yml run --rm migrate

# O manualmente
docker-compose -f docker-compose.prod.yml exec backend migrate up
```

### 6. Verificar Despliegue

```bash
# Health check
curl http://localhost:8080/health

# O usar script
./scripts/health-check.sh
```

---

## 🔄 Actualización

### Actualizar Código

```bash
# En el servidor
cd /opt/symtickets-backend

# Pull último código
git pull origin main

# Reconstruir y reiniciar
docker-compose -f docker-compose.prod.yml build
docker-compose -f docker-compose.prod.yml up -d

# Ejecutar nuevas migraciones si hay
docker-compose -f docker-compose.prod.yml run --rm migrate
```

---

## 🔒 Seguridad en Producción

### 1. Usar Reverse Proxy (Nginx)

```nginx
# /etc/nginx/sites-available/symtickets-backend
server {
    listen 80;
    server_name api.symticketscctv.com;

    location / {
        proxy_pass http://localhost:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### 2. SSL con Let's Encrypt

```bash
# Instalar Certbot
sudo apt install certbot python3-certbot-nginx

# Obtener certificado
sudo certbot --nginx -d api.symticketscctv.com
```

### 3. Backup de Base de Datos

```bash
# Script de backup diario
#!/bin/bash
BACKUP_DIR="/backups/symtickets"
DATE=$(date +%Y%m%d_%H%M%S)

docker-compose exec -T postgres pg_dump -U postgres symticketscctv > $BACKUP_DIR/backup_$DATE.sql

# Mantener solo últimos 7 días
find $BACKUP_DIR -name "backup_*.sql" -mtime +7 -delete
```

---

## 📊 Monitoreo

### Logs

```bash
# Ver logs en tiempo real
docker-compose -f docker-compose.prod.yml logs -f backend

# Ver últimos 100 líneas
docker-compose -f docker-compose.prod.yml logs --tail=100 backend
```

### Métricas

- Health check endpoint: `http://localhost:8080/health`
- Integrar con Prometheus/Grafana (opcional)
- Configurar alertas (opcional)

---

## 🐛 Troubleshooting

### Backend no inicia

```bash
# Ver logs
docker-compose logs backend

# Verificar variables de entorno
docker-compose exec backend env | grep DB_

# Verificar conexión a base de datos
docker-compose exec backend ping postgres
```

### Base de datos no conecta

```bash
# Verificar que PostgreSQL esté corriendo
docker-compose ps postgres

# Ver logs de PostgreSQL
docker-compose logs postgres

# Verificar credenciales
docker-compose exec postgres psql -U postgres -c "SELECT version();"
```

---

## 📚 Recursos Adicionales

- [Documentación Docker](https://docs.docker.com/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Nginx Reverse Proxy](https://nginx.org/en/docs/)
- [Let's Encrypt](https://letsencrypt.org/)

---

*Última actualización: Enero 2026*
