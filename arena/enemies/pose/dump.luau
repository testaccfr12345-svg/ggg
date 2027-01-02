local fs, serde = require("@lune/fs"), require("@lune/serde")
local m = require("./AKM")
fs.writeFile("ak.json", serde.encode("json", m))
print(#m.parts)
