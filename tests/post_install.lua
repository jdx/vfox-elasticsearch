-- Runs PostInstall on a tree whose symlinks lead outside the install directory once the
-- hook moves things, and checks that nothing out there changed.
-- Usage, from the repository root: lua tests/post_install.lua
local tmp = assert(io.popen("mktemp -d"):read("*l"))

local function sh(command)
  local ok = os.execute("cd '" .. tmp .. "' && " .. command)
  assert(ok == true or ok == 0, "command failed: " .. command)
end

local function read(path)
  local file = assert(io.open(tmp .. "/" .. path))
  local content = file:read("*a")
  file:close()
  return content
end

local function write(path, content)
  local file = assert(io.open(tmp .. "/" .. path, "w"))
  file:write(content)
  file:close()
end

package.path = "./lib/?.lua;" .. package.path
package.preload["http"] = function()
  return {}
end
package.preload["json"] = function()
  return {}
end
OS_TYPE, ARCH_TYPE = "linux", "amd64"
RUNTIME = { osType = "linux", archType = "amd64" }
local util = require("util")

-- A normal nested layout is promoted to the install directory
sh("mkdir -p installs/8.0.1/elasticsearch-8.0.1/bin && touch installs/8.0.1/elasticsearch-8.0.1/bin/elasticsearch && chmod +x installs/8.0.1/elasticsearch-8.0.1/bin/elasticsearch")
sh("touch installs/8.0.1/README")
util.post_install(tmp .. "/installs/8.0.1", "8.0.1")
sh("test -x installs/8.0.1/bin/elasticsearch")

-- `up` stays inside the install directory where the archive puts it and leads above it
-- once promoted, and `profile` already sits where the archive's file of that name lands
sh("rm -rf installs/8.0.1 && mkdir -p installs/8.0.1/elasticsearch-8.0.1/bin && touch installs/8.0.1/elasticsearch-8.0.1/bin/elasticsearch && chmod +x installs/8.0.1/elasticsearch-8.0.1/bin/elasticsearch")
sh("ln -s .. installs/8.0.1/elasticsearch-8.0.1/up && ln -s up/sentinel installs/8.0.1/profile")
write("installs/sentinel", "original")
write("installs/8.0.1/elasticsearch-8.0.1/profile", "replaced")
util.post_install(tmp .. "/installs/8.0.1", "8.0.1")
assert(read("installs/sentinel") == "original", "wrote outside the install directory")
assert(read("installs/8.0.1/profile") == "replaced")

-- A link where the extracted directory should be is refused
sh("rm -rf installs/8.0.1 && mkdir -p installs/8.0.1/real/bin && ln -s real installs/8.0.1/elasticsearch-8.0.1")
sh("touch installs/8.0.1/real/bin/elasticsearch && chmod +x installs/8.0.1/real/bin/elasticsearch")
assert(not pcall(util.post_install, tmp .. "/installs/8.0.1", "8.0.1"), "a linked directory was promoted")
sh("test -x installs/8.0.1/real/bin/elasticsearch")

os.execute("rm -rf '" .. tmp .. "'")
print("ok")
