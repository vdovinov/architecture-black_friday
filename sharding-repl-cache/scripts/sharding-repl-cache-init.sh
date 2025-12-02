#!/bin/bash

# запуск кластера
docker-compose -f compose.yaml up -d

sleep 60

# инициализация config servers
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

# инициализация shard1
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

# инициализация shard2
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

sleep 20

# настройка шардинга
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

sleep 20

# инициализация somedb
docker exec -i mongos1 mongosh <<EOF
use somedb
for(var i = 0; i < 1000; i++) db.helloDoc.insertOne({age:i, name:"ly"+i})
EOF

# проверка статуса шардинга
docker exec -i mongos1 mongosh --eval "sh.status()"

# инициализация redis
#docker exec -i redis1 redis-cli --cluster create redis1:6379 redis2:6379 redis3:6379 redis4:6379 redis5:6379 redis6:6379 --cluster-replicas 1

