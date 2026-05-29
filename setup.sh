#!/bin/sh

echo "⏳ Esperando que Gitea esté listo..."
until curl -s http://gitea:3000/api/v1/version > /dev/null 2>&1; do
  sleep 3
done
echo "✅ Gitea listo."

echo "👤 Creando usuario admin en Gitea..."
docker exec -u git gitea gitea admin user create \
  --username admin \
  --password admin123 \
  --email admin@lab.com \
  --admin \
  --must-change-password=false 2>/dev/null || echo "ℹ️  Admin ya existe, continuando..."

echo "⏳ Esperando que Jenkins esté listo..."
until curl -s http://jenkins:8080/login > /dev/null 2>&1; do
  sleep 3
done
echo "✅ Jenkins listo."

echo "⏳ Esperando que App PHP esté listo..."
until curl -s http://app:80 > /dev/null 2>&1; do
  sleep 3
done
echo "✅ App PHP listo."

echo "🔐 Fijando permisos directorio web..."
docker exec app-php chmod 777 /var/www/html

echo "📁 Creando repositorio php-app en Gitea..."
curl -s -X POST http://gitea:3000/api/v1/user/repos \
  -u admin:admin123 \
  -H "Content-Type: application/json" \
  -d '{
    "name": "php-app",
    "description": "Repositorio CI/CD Lab TECSUP",
    "private": false,
    "auto_init": false
  }'
echo ""

echo "🔗 Configurando webhook Gitea → Jenkins..."
curl -s -X POST http://gitea:3000/api/v1/repos/admin/php-app/hooks \
  -u admin:admin123 \
  -H "Content-Type: application/json" \
  -d '{
    "type": "gitea",
    "active": true,
    "events": ["push"],
    "config": {
      "url": "http://jenkins:8080/gitea-webhook/post",
      "content_type": "json"
    }
  }'
echo ""

echo "🔐 Fijando permisos Docker para Jenkins..."
chmod 666 /var/run/docker.sock 2>/dev/null || true

echo "🔐 Fijando permisos directorio web (Jenkins)..."
docker exec jenkins chmod 777 /var/www/html

# ── SonarQube ────────────────────────────────────────────────────────────────

echo "⏳ Esperando que SonarQube esté listo (puede tardar 2-3 min)..."
until curl -s http://sonarqube:9000/api/system/status 2>/dev/null | grep -q '"status":"UP"'; do
  sleep 10
done
echo "✅ SonarQube listo."

echo "🔑 Cambiando contraseña admin de SonarQube..."
curl -s -X POST -u admin:admin \
  "http://sonarqube:9000/api/users/change_password" \
  -d "login=admin&previousPassword=admin&password=admin123" > /dev/null
echo "✅ Contraseña actualizada."

echo "⚙️  Deshabilitando autenticación en SonarQube..."
curl -s -X POST -u admin:admin123 \
  "http://sonarqube:9000/api/settings/set" \
  -d "key=sonar.forceAuthentication&value=false" > /dev/null

echo "🔓 Dando permiso de análisis a usuarios anónimos..."
curl -s -X POST -u admin:admin123 \
  "http://sonarqube:9000/api/permissions/add_group" \
  -d "groupName=Anyone&permission=scan" > /dev/null
echo "✅ Permisos anónimos configurados."

echo "⚙️  Configurando SonarQube server en Jenkins (via XML)..."
docker exec jenkins bash -c 'cat > /var/jenkins_home/hudson.plugins.sonar.SonarGlobalConfiguration.xml << '"'"'EOF'"'"'
<?xml version="1.1" encoding="UTF-8"?>
<hudson.plugins.sonar.SonarGlobalConfiguration plugin="sonar">
  <installations>
    <hudson.plugins.sonar.SonarInstallation>
      <name>SonarQube</name>
      <serverUrl>http://sonarqube:9000</serverUrl>
      <credentialsId></credentialsId>
      <triggers>
        <skipScmCause>false</skipScmCause>
        <skipUpstreamCause>false</skipUpstreamCause>
      </triggers>
    </hudson.plugins.sonar.SonarInstallation>
  </installations>
  <buildWrapperEnabled>true</buildWrapperEnabled>
</hudson.plugins.sonar.SonarGlobalConfiguration>
EOF'
docker restart jenkins
echo "✅ SonarQube configurado en Jenkins."

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║     ✅ Setup completado exitosamente      ║"
echo "╠══════════════════════════════════════════╣"
echo "║  Gitea:     http://localhost:3000        ║"
echo "║  Jenkins:   http://localhost:8080        ║"
echo "║  App PHP:   http://localhost:8090        ║"
echo "║  SonarQube: http://localhost:9000        ║"
echo "╚══════════════════════════════════════════╝"