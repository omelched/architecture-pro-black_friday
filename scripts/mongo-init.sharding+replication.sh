#!/bin/bash

RED='\033[0;31m'
NC='\033[0m'

echo -e "${RED}Инициализация replicaset для configSvr${NC}"
docker exec -i mongoDB-configSvr mongosh --port 27019 << EOF >/dev/null 2>&1 
rs.initiate(
  {
    _id : "config_server",
       configsvr: true,
    members: [
      { _id : 0, host : "mongoDB-configSvr:27019" }
    ]
  }
);
exit();
EOF

echo -e "${RED}Инициализация replicaSet для шарда 1${NC}"
docker exec -i mongoDB-S1-M mongosh --port 27018 << EOF >/dev/null 2>&1
rs.initiate(
    {
      _id : "S1",
      members: [
        { _id : 0, host : "mongoDB-S1-M:27018" },
        { _id : 1, host : "mongoDB-S1-S1:27018" },
        { _id : 2, host : "mongoDB-S1-S2:27018" },
      ]
    }
);
exit();
EOF

echo -e "${RED}Инициализация replicaSet для шарда 2${NC}"
docker exec -i mongoDB-S2-M mongosh --port 27018 << EOF >/dev/null 2>&1
rs.initiate(
    {
      _id : "S2",
      members: [
        { _id : 0, host : "mongoDB-S2-M:27018" },
        { _id : 1, host : "mongoDB-S2-S1:27018" },
        { _id : 2, host : "mongoDB-S2-S2:27018" },
      ]
    }
);
exit();
EOF

echo -e "${RED}Инициализация роутера${NC}"
docker exec -i mongoDB-router mongosh << EOF >/dev/null 2>&1
sh.addShard( "S1/mongoDB-S1-M:27018");
sh.addShard( "S2/mongoDB-S2-M:27018");

sh.enableSharding("somedb");
sh.shardCollection("somedb.helloDoc", { "name" : "hashed" });
exit();
EOF

echo -e "${RED}Наполнение БД${NC}"
docker exec -i mongoDB-router mongosh << EOF >/dev/null 2>&1
use somedb;
for(var i = 0; i < 1000; i++) db.helloDoc.insert({age:i, name:"ly"+i});
db.helloDoc.countDocuments();
exit();
EOF