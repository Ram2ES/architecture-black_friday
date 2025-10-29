# MongoDB Sharding + Replication + Redis Cache

Проект демонстрирует MongoDB шардированный кластер с репликацией и Redis кешированием для оптимизации производительности.

## Архитектура

- **MongoDB Router (mongos)**: порт 27020
- **Config Server**: порт 27017 (replica set: config_server)
- **Shard 1** (replica set с 3 узлами):
  - Primary: порт 27018
  - Replica 1: порт 27118
  - Replica 2: порт 27218
- **Shard 2** (replica set с 3 узлами):
  - Primary: порт 27019
  - Replica 1: порт 27119
  - Replica 2: порт 27219
- **Redis Cache**: порт 6379
- **FastAPI приложение**: порт 8080

## Как запустить

Запускаем MongoDB шардированный кластер с репликацией, Redis и приложение:

```shell
docker compose up -d
```

Mongodb автоматически заполнится данными из скрипта выполнением скрипта ./scripts/mongo-init.sh, указанным в docker compose.

### Проверка инициализации в логах
Результаты инициализации кластера и заполнения БД можно посмотреть в логах mongo-init:
```shell
docker logs mongo-init
```

## Как проверить

### Если вы запускаете проект на локальной машине

Откройте в браузере http://localhost:8080

API возвращает:
- Общее количество документов в базе
- Количество документов в каждом шарде
- Статусы реплик в каждом шарде

```json
"collections": {
    "helloDoc":{
        "documents_count":1000,
        "shards_distribution": {
            "shard1":{
                "count":492,
                "size_bytes":23059
            },
            "shard2":{
                "count":508,
                "size_bytes":23831
            }
        }
    }
}
```
```json
  "shards_replicas": {
    "shard1": {
      "replica_set_name": "shard1",
      "members_count": 3,
      "members": [
        {
          "name": "shard1-primary:27018",
          "state": "PRIMARY",
          "health": 1
        },
        {
          "name": "shard1-replica1:27118",
          "state": "SECONDARY",
          "health": 1
        },
        {
          "name": "shard1-replica2:27218",
          "state": "SECONDARY",
          "health": 1
        }
      ]
    },
    "shard2": {
      "replica_set_name": "shard2",
      "members_count": 3,
      "members": [
        {
          "name": "shard2-primary:27019",
          "state": "PRIMARY",
          "health": 1
        },
        {
          "name": "shard2-replica1:27119",
          "state": "SECONDARY",
          "health": 1
        },
        {
          "name": "shard2-replica2:27219",
          "state": "SECONDARY",
          "health": 1
        }
      ]
    }
  }
```

### Проверка кэширования
```
http://localhost:8080/helloDoc/users
```

### Если вы запускаете проект на предоставленной виртуальной машине

Узнать белый ip виртуальной машины

```shell
curl --silent http://ifconfig.me
```

Откройте в браузере http://<ip виртуальной машины>:8080

## Доступные эндпоинты

Список доступных эндпоинтов, swagger http://<ip виртуальной машины>:8080/docs