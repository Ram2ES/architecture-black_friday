#!/bin/bash

echo "Ожидание запуска MongoDB сервисов..."
sleep 10

echo "Шаг 1: Инициализация Config Server Replica Set"
until mongosh --host configSrv --port 27017 --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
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

echo "Шаг 2: Инициализация Shard 1 Replica Set (3 ноды)"
until mongosh --host shard1-primary --port 27018 --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
  echo "Ожидание shard1-primary..."
  sleep 2
done

mongosh --host shard1-primary --port 27018 --quiet <<EOF
rs.initiate({
  _id: "shard1",
  members: [
    { _id: 0, host: "shard1-primary:27018", priority: 2 },
    { _id: 1, host: "shard1-replica1:27118", priority: 1 },
    { _id: 2, host: "shard1-replica2:27218", priority: 1 }
  ]
})
EOF

sleep 10

echo "Шаг 3: Инициализация Shard 2 Replica Set (3 ноды)"
until mongosh --host shard2-primary --port 27019 --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
  echo "Ожидание shard2-primary..."
  sleep 2
done

mongosh --host shard2-primary --port 27019 --quiet <<EOF
rs.initiate({
  _id: "shard2",
  members: [
    { _id: 0, host: "shard2-primary:27019", priority: 2 },
    { _id: 1, host: "shard2-replica1:27119", priority: 1 },
    { _id: 2, host: "shard2-replica2:27219", priority: 1 }
  ]
})
EOF

sleep 10

echo "Шаг 4: Ожидание готовности роутера..."
until mongosh --host mongos_router --port 27020 --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
  echo "Ожидание mongos_router..."
  sleep 2
done

echo "Добавление шардов в роутер"
mongosh --host mongos_router --port 27020 --quiet <<EOF
sh.addShard("shard1/shard1-primary:27018,shard1-replica1:27118,shard1-replica2:27218")
sh.addShard("shard2/shard2-primary:27019,shard2-replica1:27119,shard2-replica2:27219")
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
echo "Шаг 8: Финальная статистика"
mongosh --host mongos_router --port 27020 --quiet <<EOF
use somedb
print("=== Статистика по шардам ===")
var stats = db.helloDoc.stats()
print("Всего документов: " + stats.count)
print("")
print("Распределение по шардам:")
for (var shard in stats.shards) {
  print("  " + shard + ": " + stats.shards[shard].count + " документов")
}
EOF

echo ""
echo "Шаг 9: Проверка статуса реплик"
mongosh --host shard1-primary --port 27018 --quiet <<EOF
print("=== Статус Shard 1 Replica Set ===")
rs.status().members.forEach(function(member) {
  print(member.name + " - " + member.stateStr)
})
EOF

echo ""
mongosh --host shard2-primary --port 27019 --quiet <<EOF
print("=== Статус Shard 2 Replica Set ===")
rs.status().members.forEach(function(member) {
  print(member.name + " - " + member.stateStr)
})
EOF

echo ""
echo "Инициализация завершена!"
