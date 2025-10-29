# pymongo-api

## Как запустить

Запускаем MongoDB шардированный кластер с репликацией и приложение

```shell
docker compose up -d
```

Mongodb автоматически заполнится данными из скрипта выполнением скрипта ./scripts/mongo-init.sh, указанным в docker compose.

### Проверка шардирования в логах
Результаты заполнения БД файлами можно посмотреть в логах mongo-init:
```shell
docker logs mongo-init
```

## Как проверить

### Если вы запускаете проект на локальной машине

Откройте в браузере http://localhost:8080
Доработан запрос - возвращает количество документов в каждом шарде.
Доработан запрос - возвращает статусы реплик в шардах.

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

### Если вы запускаете проект на предоставленной виртуальной машине

Узнать белый ip виртуальной машины

```shell
curl --silent http://ifconfig.me
```

Откройте в браузере http://<ip виртуальной машины>:8080

## Доступные эндпоинты

Список доступных эндпоинтов, swagger http://<ip виртуальной машины>:8080/docs