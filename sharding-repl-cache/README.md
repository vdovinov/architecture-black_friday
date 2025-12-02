# Задание 4. Кеширование

## Шаги для инициализации шардирования, репликации в MongoDB и кэширования в Redis:

Указаны в shell-скрипте [sharding-repl-cache-init.sh](scripts/sharding-repl-cache-init.sh)

1) запуск кластера
````shell
docker-compose -f compose.yaml up -d
````

2) инициализация config servers
````shell
docker exec -i config1 mongosh --port 27019 <<EOF
rs.initiate(
  {
    _id: "configReplSet",
    configsvr: true,
    members: [
      { _id: 0, host: "config1:27019" },
      { _id: 1, host: "config2:27029" },
      { _id: 2, host: "config3:27039" }
    ]
  }
);
EOF
````

3) инициализация shard1
````shell
docker exec -i shard1_node1 mongosh --port 27018 <<EOF
rs.initiate(
  {
    _id: "shard1ReplSet",
    members: [
      { _id: 0, host: "shard1_node1:27018" },
      { _id: 1, host: "shard1_node2:27018" },
      { _id: 2, host: "shard1_node3:27018" }
    ]
  }
);
EOF
````

4)  инициализация shard2
````shell
docker exec -i shard2_node1 mongosh --port 27028 <<EOF
rs.initiate(
  {
    _id: "shard2ReplSet",
    members: [
      { _id: 0, host: "shard2_node1:27028" },
      { _id: 1, host: "shard2_node2:27028" },
      { _id: 2, host: "shard2_node3:27028" }
    ]
  }
);
EOF
````

5) настройка шардинга
````shell
docker exec -i mongos1 mongosh <<EOF
sh.addShard("shard1ReplSet/shard1_node1:27018,shard1_node2:27018,shard1_node3:27018");
sh.addShard("shard2ReplSet/shard2_node1:27028,shard2_node2:27028,shard2_node3:27028");
sh.enableSharding("somedb");
db.adminCommand({
  shardCollection: "somedb.helloDoc",
  key: { _id: "hashed" }
});
db.helloDoc.createIndex({ _id: 1 });
EOF
````

6) инициализация somedb
````shell
docker exec -i mongos1 mongosh <<EOF
use somedb
for(var i = 0; i < 1000; i++) db.helloDoc.insertOne({age:i, name:"ly"+i})
EOF
````

7) проверка статуса шардинга
````shell
docker exec -i mongos1 mongosh --eval "sh.status()"
````