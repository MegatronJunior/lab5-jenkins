# Лабораторная работа №5 - Jenkins

CI/CD для Flask-приложения с использованием Jenkins, Allure, SonarQube, Nexus и Ansible.

## Pipeline

- lab5-build - сборка, тестирование, генерация отчёта Allure, статический анализ и публикация артефакта в Nexus.
- lab5-deploy - скачивание артефакта, проверка SHA256 и развёртывание через Ansible.

## Запуск

```bash
bash scripts/up.sh
bash scripts/passwords.sh
```

| Сервис | Адрес |
|---|---|
| Jenkins | http://localhost:8080 |
| Nexus | http://localhost:8081 |
| SonarQube | http://localhost:9000 |
| Приложение | http://localhost:8082 |

Логин - admin. Пароли генерируются автоматически.

При первом входе в Nexus необходимо ознакомиться с лицензионным соглашением и принять его для работы с артефактами.

В Jenkins запустить lab5-build. Pipeline lab5-deploy запускается автоматически.

Отчёт Allure сохраняется в артефактах сборки. Файл index.html необходимо скачать и открыть локально.

## Проверка

```bash
bash scripts/test.sh
```

## Остановка

```bash
docker compose stop
```

Скриншоты результатов находятся в директории screenshots.
