#!/bin/bash

echo "Ожидание запуска MongoDB сервисов..."
sleep 10

echo "Шаг 1: Инициализация Config Server Replica Set"
until mongosh --host configSrv --port 27017 --quiet --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
  echo "Ожидание configSrv..."
  sleep 2
done

mongosh --host configSrv --port 27017 --quiet <<EOF
rs.initiate({
  _id: "config_server",
  configsvr: true,
  members: [{ _id: 0, host: "configSrv:27017" }]
})
EOF

sleep 5

echo "Шаг 2: Инициализация Shard 1 Replica Set"
until mongosh --host shard1 --port 27018 --quiet --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
  echo "Ожидание shard1..."
  sleep 2
done

mongosh --host shard1 --port 27018 --quiet <<EOF
rs.initiate({
  _id: "shard1",
  members: [{ _id: 0, host: "shard1:27018" }]
})
EOF

sleep 5

echo "Шаг 3: Инициализация Shard 2 Replica Set"
until mongosh --host shard2 --port 27019 --quiet --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
  echo "Ожидание shard2..."
  sleep 2
done

mongosh --host shard2 --port 27019 --quiet <<EOF
rs.initiate({
  _id: "shard2",
  members: [{ _id: 0, host: "shard2:27019" }]
})
EOF

sleep 10

echo "Шаг 4: Ожидание готовности роутера..."
until mongosh --host mongos_router --port 27020 --quiet --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
  echo "Ожидание mongos_router..."
  sleep 2
done

echo "Добавление шардов в роутер"
mongosh --host mongos_router --port 27020 --quiet <<EOF
sh.addShard("shard1/shard1:27018")
sh.addShard("shard2/shard2:27019")
EOF

sleep 3

echo "Шаг 5: Включение шардирования на базе данных и создание шардированной коллекции"
mongosh --host mongos_router --port 27020 --quiet <<EOF
sh.enableSharding("somedb")

sh.shardCollection("somedb.helloDoc", { name: "hashed" })
print("Коллекция создана")
EOF

sleep 3

echo "Шаг 6: Добавление 1000 записей"
mongosh --host mongos_router --port 27020 --quiet <<EOF
use somedb
for(var i = 0; i < 1000; i++) {
  db.helloDoc.insertOne({age: i, name: "ly" + i})
}
print("Добавлено 1000 документов")
EOF

echo "Шаг 7: Проверка распределения данных по шардам"
mongosh --host mongos_router --port 27020 --quiet <<EOF
use somedb
db.helloDoc.getShardDistribution()
EOF

echo ""
echo "Шаг 8: Статистика"
mongosh --host mongos_router --port 27020 --quiet <<EOF
use somedb
print("=== Статистика по шардам ===")
var stats = db.helloDoc.stats()
print("Всего документов: " + stats.count)
print("")
print("Распределение по шардам:")
for (var shard in stats.shards) {
  print(shard + ": " + stats.shards[shard].count + " документов")
}
EOF

echo ""
echo "Инициализация завершена!"
