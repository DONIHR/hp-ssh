#!/bin/bash
NODE_OPTIONS=--experimental-sqlite node -e '
const {DatabaseSync}=require("node:sqlite");
const p=process.env.HOME+"/.9router/db/data.sqlite";
const db=new DatabaseSync(p,{readOnly:true});
const q=(s)=>{try{return db.prepare(s).get()}catch(e){return {err:e.message.slice(0,60)}}};
console.log("HP usageHistory:", JSON.stringify(q("select count(*) c, max(timestamp) last from usageHistory")));
console.log("kolom:", db.prepare("pragma table_info(usageHistory)").all().map(r=>r.name).join(","));
console.log("requestDetails:", JSON.stringify(q("select count(*) c from requestDetails")));
' 2>&1 | grep -av ExperimentalWarning