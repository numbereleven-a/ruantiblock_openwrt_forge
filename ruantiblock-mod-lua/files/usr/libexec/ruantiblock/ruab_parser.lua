#!/usr/bin/env lua

--[[
 (с) 2025 gSpot (https://github.com/gSpotx2f/ruantiblock_openwrt)

 lua == 5.1
--]]

-------------------------- Class constructor -------------------------

local function Class(super, t)
    local class = t or {}
    local function instance_constructor(cls, t)
        local instance = t or {}
        setmetatable(instance, cls)
        instance.__class = cls
        return instance
    end
    if not super then
        local mt = {__call = instance_constructor}
        mt.__index = mt
        setmetatable(class, mt)
    elseif type(super) == "table" and super.__index and super.__call then
        setmetatable(class, super)
        class.__super = super
    else
        error("Argument error! Incorrect object of a 'super'")
    end
    class.__index = class
    class.__call = instance_constructor
    return class
end

------------------------------ Settings ------------------------------

local Config = Class(nil, {
    environ_table = {
        ["BLLIST_SOURCE"] = true,
        ["BLLIST_MODE"] = true,
        ["BLLIST_ALT_NSLOOKUP"] = true,
        ["BLLIST_ALT_DNS_ADDR"] = true,
        ["BLLIST_ENABLE_IDN"] = true,
        ["BLLIST_GR_EXCLUDED_SLD_FILE"] = true,
        ["BLLIST_GR_EXCLUDED_SLD_MASKS_FILE"] = true,
        ["BLLIST_FQDN_FILTER"] = true,
        ["BLLIST_FQDN_FILTER_TYPE"] = true,
        ["BLLIST_FQDN_FILTER_FILE"] = true,
        ["BLLIST_IP_FILTER"] = true,
        ["BLLIST_IP_FILTER_TYPE"] = true,
        ["BLLIST_IP_FILTER_FILE"] = true,
        ["BLLIST_SD_LIMIT"] = true,
        ["BLLIST_IP_LIMIT"] = true,
        ["BLLIST_GR_EXCLUDED_NETS_FILE"] = true,
        ["BLLIST_MIN_ENTRIES"] = true,
        ["BLLIST_STRIP_WWW"] = true,
        ["NFT_TABLE"] = true,
        ["NFT_TABLE_DNSMASQ"] = true,
        ["NFTSET_CIDR"] = true,
        ["NFTSET_IP"] = true,
        ["NFTSET_DNSMASQ"] = true,
        ["NFTSET_CIDR_STRING_MAIN"] = true,
        ["NFTSET_IP_STRING_MAIN"] = true,
        ["DNSMASQ_DATA_FILE"] = true,
        ["IP_DATA_FILE"] = true,
        ["UPDATE_STATUS_FILE"] = true,
        ["RBL_ALL_URL"] = true,
        ["RBL_IP_URL"] = true,
        ["RBL_DPI_URL"] = true,
        ["ZI_ALL_URL"] = true,
        ["AF_IP_FULL_URL"] = true,
        ["AF_IP_URL"] = true,
        ["AF_NET_URL"] = true,
        ["AF_FQDN_URL"] = true,
        ["FZ_URL"] = true,
        ["DL_IPSET_URL"] = true,
        ["DL_DMASK_URL"] = true,
        ["DL_STAT_URL"] = true,
        ["RBL_ENCODING"] = true,
        ["ZI_ENCODING"] = true,
        ["AF_ENCODING"] = true,
        ["FZ_ENCODING"] = true,
        ["BLLIST_SUMMARIZE_IP"] = true,
        ["BLLIST_SUMMARIZE_CIDR"] = true,
        ["BLLIST_FQDN_EXCLUDED_ENABLE"] = true,
        ["BLLIST_FQDN_EXCLUDED_FILE"] = true,
        ["BLLIST_IP_EXCLUDED_ENABLE"] = true,
        ["BLLIST_IP_EXCLUDED_FILE"] = true,
        ["BLLIST_CIDR_EXCLUDED_ENABLE"] = true,
        ["BLLIST_CIDR_EXCLUDED_FILE"] = true,
        ["BLLIST_ORG_EXCLUDED_ENABLE"] = true,
        ["BLLIST_ORG_EXCLUDED_FILE"] = true,
    },
    BLLIST_FQDN_FILTER_PATTERNS = {},
    BLLIST_IP_FILTER_PATTERNS = {},
    BLLIST_GR_EXCLUDED_SLD_PATTERNS = {},
    BLLIST_GR_EXCLUDED_SLD_MASKS_PATTERNS = {},
    BLLIST_GR_EXCLUDED_NETS_PATTERNS = {},
    BLLIST_FQDN_EXCLUDED_ITEMS = {},
    BLLIST_IP_EXCLUDED_ITEMS = {},
    BLLIST_CIDR_EXCLUDED_ITEMS = {},
    BLLIST_ORG_EXCLUDED_ITEMS = {},
    -- iconv type: standalone iconv or lua-iconv (standalone, lua)
    ICONV_TYPE = "standalone",
    -- standalone iconv
    ICONV_CMD = "iconv",
    WGET_CMD = "wget -q -O -",
    CA_BUNDLE = "/etc/ssl/certs/ca-certificates.crt",
    encoding = "UTF-8",
    site_encoding = "",
    http_send_headers = {
        ["User-Agent"] = "Mozilla/5.0 (X11; Linux x86_64; rv:144.0) Gecko/20100101 Firefox/144.0",
    },
    connect_timeout = nil,
})
Config.wget_user_agent = (Config.http_send_headers["User-Agent"]) and ' -U "' .. Config.http_send_headers["User-Agent"] .. '"' or ''

-- Loading external config

function Config:load_config(t)
    local config_sets = {}
    local config_arrays = {
        ["RBL_ALL_URL"] = true,
        ["RBL_IP_URL"] = true,
        ["RBL_DPI_URL"] = true,
        ["ZI_ALL_URL"] = true,
        ["AF_IP_FULL_URL"] = true,
        ["AF_IP_URL"] = true,
        ["AF_NET_URL"] = true,
        ["AF_FQDN_URL"] = true,
        ["FZ_URL"] = true,
        ["DL_IPSET_URL"] = true,
        ["DL_DMASK_URL"] = true,
        ["DL_STAT_URL"] = true,
    }
    for k, v in pairs(t) do
        if config_sets[k] then
            local value_table = {}
            for i in v:gmatch('[^" ]+') do
                value_table[i] = true
            end
            self[k] = value_table
        elseif config_arrays[k] then
            local value_table = {}
            for i in v:gmatch('[^" ]+') do
                value_table[#value_table + 1] = i
            end
            self[k] = value_table
        else
            self[k] = v:match("^[0-9.]+$") and tonumber(v) or v:gsub('"', '')
        end
    end
end

function Config:load_environ_config()
    local cfg_table = {}
    for var in pairs(self.environ_table) do
        local val = os.getenv(var)
        if val then
            cfg_table[var] = val
        end
    end
    self:load_config(cfg_table)
end

Config:load_environ_config()

local function remap_bool(val)
    return (val ~= 0 and val ~= false and val ~= nil) and true or false
end

Config.BLLIST_ALT_NSLOOKUP = remap_bool(Config.BLLIST_ALT_NSLOOKUP)
Config.BLLIST_ENABLE_IDN = remap_bool(Config.BLLIST_ENABLE_IDN)
Config.BLLIST_FQDN_FILTER_TYPE = remap_bool(Config.BLLIST_FQDN_FILTER_TYPE)
Config.BLLIST_IP_FILTER_TYPE = remap_bool(Config.BLLIST_IP_FILTER_TYPE)
Config.BLLIST_STRIP_WWW = remap_bool(Config.BLLIST_STRIP_WWW)
Config.BLLIST_FQDN_FILTER = remap_bool(Config.BLLIST_FQDN_FILTER)
Config.BLLIST_IP_FILTER = remap_bool(Config.BLLIST_IP_FILTER)
Config.BLLIST_SUMMARIZE_IP = remap_bool(Config.BLLIST_SUMMARIZE_IP)
Config.BLLIST_SUMMARIZE_CIDR = remap_bool(Config.BLLIST_SUMMARIZE_CIDR)
Config.BLLIST_FQDN_EXCLUDED_ENABLE = remap_bool(Config.BLLIST_FQDN_EXCLUDED_ENABLE)
Config.BLLIST_IP_EXCLUDED_ENABLE = remap_bool(Config.BLLIST_IP_EXCLUDED_ENABLE)
Config.BLLIST_CIDR_EXCLUDED_ENABLE = remap_bool(Config.BLLIST_CIDR_EXCLUDED_ENABLE)
Config.BLLIST_ORG_EXCLUDED_ENABLE = remap_bool(Config.BLLIST_ORG_EXCLUDED_ENABLE)

-- Importing packages

local function prequire(package)
    local ret_val, pkg = pcall(require, package)
    return ret_val and pkg
end

local http = prequire("socket.http")
local https = prequire("ssl.https")
local ltn12 = prequire("ltn12")
if not ltn12 then
    error("You need to install luasocket or ltn12...")
end

local idn = prequire("idn")
if Config.BLLIST_ENABLE_IDN and not idn then
    error("You need to install idn.lua (github.com/haste/lua-idn) or 'BLLIST_ENABLE_IDN' must be set to '0'")
end
local iconv = prequire("iconv")

local it
if prequire("bit") then
    it = prequire("iptool")
end
if not it then
    Config.BLLIST_SUMMARIZE_CIDR = false
    Config.BLLIST_SUMMARIZE_IP = false
    Config.BLLIST_CIDR_EXCLUDED_ENABLE = false
end
--[[
local zlib = prequire("zlib")
if Config.BLLIST_ENABLE_IDN and not idn then
    error("You need to install lua-lzlib...")
end
--]]

-- Iconv check

if Config.ICONV_TYPE == "standalone" then
    local handler = io.popen("which " .. Config.ICONV_CMD)
    local ret_val = handler:read("*l")
    handler:close()
    if not ret_val then
        Config.ICONV_CMD = nil
    end
elseif Config.ICONV_TYPE == "lua" then
else
    error("Config.ICONV_TYPE should be either 'lua' or 'standalone'")
end

-- Loading filters

function Config:load_filter_files()
    local function load_file(file, t, is_array, func)
        local file_handler = io.open(file, "r")
        if file_handler then
            for line in file_handler:lines() do
                if #line > 0 and not line:match("^#") then
                    if func then
                        line = func(line)
                    end
                    if line ~= nil then
                        if is_array then
                            t[#t + 1] = line
                        else
                            t[line] = true
                        end
                    end
                end
            end
            file_handler:close()
        end
    end

    if self.BLLIST_FQDN_FILTER then
        load_file(self.BLLIST_FQDN_FILTER_FILE, self.BLLIST_FQDN_FILTER_PATTERNS, true)
    end
    if self.BLLIST_IP_FILTER then
        load_file(self.BLLIST_IP_FILTER_FILE, self.BLLIST_IP_FILTER_PATTERNS, true)
    end
    if self.BLLIST_GR_EXCLUDED_SLD_FILE then
        load_file(self.BLLIST_GR_EXCLUDED_SLD_FILE, self.BLLIST_GR_EXCLUDED_SLD_PATTERNS)
    end
    if self.BLLIST_GR_EXCLUDED_SLD_MASKS_FILE then
        load_file(self.BLLIST_GR_EXCLUDED_SLD_MASKS_FILE, self.BLLIST_GR_EXCLUDED_SLD_MASKS_PATTERNS, true)
    end
    if self.BLLIST_GR_EXCLUDED_NETS_FILE then
        load_file(self.BLLIST_GR_EXCLUDED_NETS_FILE, self.BLLIST_GR_EXCLUDED_NETS_PATTERNS)
    end
    if self.BLLIST_FQDN_EXCLUDED_ENABLE then
        load_file(self.BLLIST_FQDN_EXCLUDED_FILE, self.BLLIST_FQDN_EXCLUDED_ITEMS)
    end
    if self.BLLIST_IP_EXCLUDED_ENABLE then
        load_file(self.BLLIST_IP_EXCLUDED_FILE, self.BLLIST_IP_EXCLUDED_ITEMS)
        -- Do not recreate excluded addresses by collapsing other hosts to /24.
        for entry in pairs(self.BLLIST_IP_EXCLUDED_ITEMS) do
            local subnet = entry:match("^(%d+%.%d+%.%d+%.)%d+$") or entry:match("^(%d+%.%d+%.%d+%.)0/24$")
            if subnet then self.BLLIST_GR_EXCLUDED_NETS_PATTERNS[subnet] = true end
        end
    end
    if self.BLLIST_CIDR_EXCLUDED_ENABLE then
        load_file(self.BLLIST_CIDR_EXCLUDED_FILE, self.BLLIST_CIDR_EXCLUDED_ITEMS, true,
            function(l)
                if l:match("^%d%d?%d?%.%d%d?%d?%.%d%d?%d?%.%d%d?%d?/%d%d?$") then
                    local a, p = it.get_network_addr(l)
                    if a ~= nil and p ~= nil then
                        return { [1] = a, [2] = p }
                    end
                end
                return
            end
        )
    end
    if self.BLLIST_ORG_EXCLUDED_ENABLE then
        load_file(self.BLLIST_ORG_EXCLUDED_FILE, self.BLLIST_ORG_EXCLUDED_ITEMS)
    end
end

function Config:check_filter(str, filter_patterns, reverse)
    if filter_patterns and str then
        for _, pattern in ipairs(filter_patterns) do
            if str:match(pattern) then
                return not reverse
            end
        end
    end
    return reverse
end

function Config:check_sld_masks(sld)
    if #self.BLLIST_GR_EXCLUDED_SLD_MASKS_PATTERNS > 0 then
        for _, pattern in ipairs(self.BLLIST_GR_EXCLUDED_SLD_MASKS_PATTERNS) do
            if sld:find(pattern) then
                return true
            end
        end
    end
    return false
end

function Config:check_cidr_overlap_ip(ip)
    if #self.BLLIST_CIDR_EXCLUDED_ITEMS > 0 then
        for _, net in ipairs(self.BLLIST_CIDR_EXCLUDED_ITEMS) do
            if it.overlap_ip(ip, net) then
                return true
            end
        end
    end
    return false
end

function Config:check_cidr_overlap_net(ip)
    if #self.BLLIST_CIDR_EXCLUDED_ITEMS > 0 then
        for _, net in ipairs(self.BLLIST_CIDR_EXCLUDED_ITEMS) do
            if it.overlap_net(ip, net) then
                return true
            end
        end
    end
    return false
end

function Config:can_group_subnet(subnet)
    return not self.BLLIST_GR_EXCLUDED_NETS_PATTERNS[subnet]
        and not (self.BLLIST_CIDR_EXCLUDED_ENABLE and self:check_cidr_overlap_net(subnet .. "0/24"))
end

Config:load_filter_files()

------------------------------ Classes -------------------------------

local BlackListParser = Class(Config, {
    ip_pattern = "%d%d?%d?%.%d%d?%d?%.%d%d?%d?%.%d%d?%d?",
    cidr_pattern = "%d%d?%d?%.%d%d?%d?%.%d%d?%d?%.%d%d?%d?/%d%d?",
    fqdn_pattern = "[a-z0-9_%.%-]-[a-z0-9_%-]+%.[a-z0-9%.%-]+",
    url = {[1] = "http://127.0.0.1"},
    records_separator = "\n",
})

function BlackListParser:new(t)
    -- extended instance constructor
    local instance = self(t)
    instance.url = instance["url"] or self.url
    instance.records_separator = instance["records_separator"] or self.records_separator
    instance.site_encoding = instance["site_encoding"] or self.site_encoding
    instance.cidr_count = 0
    instance.cidr_table = {}
    instance.ip_subnet_table = {}
    instance.ip_subnet_capped = {}
    instance.ip_records_count = 0
    instance.ip_count = 0
    instance.ip_table = {}
    instance.sld_table = {}
    instance.sld_capped = {}
    instance.fqdn_count = 0
    instance.fqdn_records_count = 0
    instance.fqdn_table = {}
    instance.iconv_handler_fqdn = iconv and iconv.open(instance.encoding, instance.site_encoding) or nil
    instance.iconv_handler_org = iconv and iconv.open(instance.site_encoding, instance.encoding) or nil
    instance.buff = ""
    instance.http_codes = {}
    return instance
end

local function shell_quote_single(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

function BlackListParser:encoding_iconv(input, from, to)
    local output
    local cmd = 'printf \'%s\' ' .. shell_quote_single(input)
        .. ' | ' .. self.ICONV_CMD
        .. ' -f ' .. shell_quote_single(from)
        .. ' -t ' .. shell_quote_single(to)
    local handler = assert(io.popen(cmd, 'r'))
    output = handler:read("*a")
    handler:close()
    return (output)
end

function BlackListParser:encoding_lua(input, handler)
    local output
    if handler then
        output = handler:iconv(input)
    end
    return (output)
end

function BlackListParser:convert_encoding(input, handler, from, to)
    local output
    if self.ICONV_TYPE == "lua" then
        output = self:encoding_lua(input, handler)
    elseif self.ICONV_TYPE == "standalone" and self.ICONV_CMD then
        output = self:encoding_iconv(input, from, to)
    end
    return (output)
end

function BlackListParser:convert_to_punycode(input)
    if self.site_encoding and self.site_encoding ~= "" then
        input = self:convert_encoding(input, self.iconv_handler_fqdn, self.site_encoding, self.encoding)
    end
    return input and (idn.encode(input))
end

function BlackListParser:get_subnet(ip)
    return ip:match("^(%d+%.%d+%.%d+%.)%d+$")
end

local function valid_ipv4(ip)
    local a, b, c, d = ip:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
    if not a then
        return false
    end
    for _, octet in ipairs({a, b, c, d}) do
        if (#octet > 1 and octet:sub(1, 1) == "0") or tonumber(octet) > 255 then
            return false
        end
    end
    return true
end

local function normalize_cidr(address, prefix)
    if not address or not prefix or (#prefix > 1 and prefix:sub(1, 1) == "0") then
        return nil
    end
    local prefix_num = tonumber(prefix)
    if not prefix_num or prefix_num < 0 or prefix_num > 32 or not valid_ipv4(address) then
        return nil
    end
    local a, b, c, d = address:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
    local ip_int = tonumber(a) * 16777216 + tonumber(b) * 65536 + tonumber(c) * 256 + tonumber(d)
    local step = 2 ^ (32 - prefix_num)
    local net_int = math.floor(ip_int / step) * step
    return string.format(
        "%d.%d.%d.%d/%d",
        math.floor(net_int / 16777216) % 256,
        math.floor(net_int / 65536) % 256,
        math.floor(net_int / 256) % 256,
        net_int % 256,
        prefix_num
    )
end

local function valid_ascii_fqdn(value, pattern)
    if not value or #value == 0 or #value > 253 or value:sub(1, 1) == "." or value:sub(-1) == "." or value:find("..", 1, true) then
        return false
    end
    if not value:match("^" .. pattern .. "$") then
        return false
    end
    for label in value:gmatch("([^.]+)") do
        if #label > 63 or label:sub(1, 1) == "-" or label:sub(-1) == "-" then
            return false
        end
    end
    return true
end

function BlackListParser:ip_value_processing(value)
    if value and value ~= "" then
        for ip_entry in value:gmatch(self.ip_pattern .. "/?%d*") do
            if self.BLLIST_IP_EXCLUDED_ENABLE and self.BLLIST_IP_EXCLUDED_ITEMS[ip_entry] then
            else
                if not self.BLLIST_IP_FILTER or (self.BLLIST_IP_FILTER and not self:check_filter(ip_entry, self.BLLIST_IP_FILTER_PATTERNS, self.BLLIST_IP_FILTER_TYPE)) then
                    if ip_entry:match("^" .. self.ip_pattern .. "$") and valid_ipv4(ip_entry) and not self.ip_table[ip_entry] then
                        if not (self.BLLIST_CIDR_EXCLUDED_ENABLE and self:check_cidr_overlap_ip(ip_entry)) then
                            local subnet = self:get_subnet(ip_entry)
                            if subnet then
                                if not self.BLLIST_IP_LIMIT or self.BLLIST_IP_LIMIT == 0
                                    or (self.ip_subnet_table[subnet] or 0) < self.BLLIST_IP_LIMIT
                                    or not self:can_group_subnet(subnet) then
                                    self.ip_table[ip_entry] = subnet
                                    self.ip_subnet_table[subnet] = (self.ip_subnet_table[subnet] or 0) + 1
                                    self.ip_count = self.ip_count + 1
                                else
                                    self.ip_subnet_capped[subnet] = true
                                end
                            end
                        end
                    elseif ip_entry:match("^" .. self.cidr_pattern .. "$") then
                        local address, prefix = ip_entry:match("^([^/]+)/(%d+)$")
                        local normalized = normalize_cidr(address, prefix)
                        if normalized
                            and not (self.BLLIST_IP_EXCLUDED_ENABLE and self.BLLIST_IP_EXCLUDED_ITEMS[normalized])
                            and not self.cidr_table[normalized] then
                            self.cidr_table[normalized] = true
                            self.cidr_count = self.cidr_count + 1
                        end
                    end
                end
            end
        end
    end
end

function BlackListParser:get_sld(fqdn)
    return fqdn:match("^[a-z0-9_%.%-]-([a-z0-9_%-]+%.[a-z0-9%-]+)$")
end

function BlackListParser:fqdn_value_processing(value)
    value = value:gsub("%*%.", ""):gsub("%.$", ""):lower()
    if self.BLLIST_STRIP_WWW then
        value = value:gsub("^www[0-9]?%.", "")
    end
    if self.BLLIST_FQDN_EXCLUDED_ENABLE and self.BLLIST_FQDN_EXCLUDED_ITEMS[value] then
        return true
    end
    if not self.BLLIST_FQDN_FILTER or (self.BLLIST_FQDN_FILTER and not self:check_filter(value, self.BLLIST_FQDN_FILTER_PATTERNS, self.BLLIST_FQDN_FILTER_TYPE)) then
        if valid_ascii_fqdn(value, self.fqdn_pattern) then
        elseif self.BLLIST_ENABLE_IDN and value:find("[\128-\255]") and value:sub(1, 1) ~= "." and not value:find("..", 1, true) and value:match('^[^\'",%%\\/&%?%s;`$|<>%(%){}%[%]:]+%.[^\'",%%\\/&%?%.%s;`$|<>%(%){}%[%]:]+%.?$') then
            value = self:convert_to_punycode(value)
            if not value or not valid_ascii_fqdn(value, self.fqdn_pattern) then
                return false
            end
        else
            return false
        end
        local sld = self:get_sld(value)
        if not sld then
            return false
        end
        if not self.fqdn_table[value] then
            if (self.BLLIST_GR_EXCLUDED_SLD_PATTERNS[sld] or self:check_sld_masks(sld)) or ((not self.BLLIST_SD_LIMIT or self.BLLIST_SD_LIMIT == 0) or (not self.sld_table[sld] or self.sld_table[sld] < self.BLLIST_SD_LIMIT)) then
                self.fqdn_table[value] = sld
                self.sld_table[sld] = (self.sld_table[sld] or 0) + 1
                self.fqdn_count = self.fqdn_count + 1
            else
                self.sld_capped[sld] = true
            end
        end
    end
    return true
end

function BlackListParser:org_value_processing(value)
    if value == "" then
        return false
    end
    if self.BLLIST_ORG_EXCLUDED_ENABLE and self.BLLIST_ORG_EXCLUDED_ITEMS[value] then
        return true
    end
    return false
end

function BlackListParser:parser_func()
    -- Must be overridden by a subclass
    error("Method BlackListParser:parser_func() must be overridden by a subclass!")
end

function BlackListParser:prepare_data()
    return function(chunk)
        return chunk
    end
end

function BlackListParser:chunk_buffer()
    local ret_value = ""
    local last_chunk
    return function(chunk)
        if last_chunk then
            return nil
        end
        if chunk then
            self.buff = self.buff .. chunk
            local last_rs_position = select(2, self.buff:find("^.*" .. self.records_separator))
            if last_rs_position then
                ret_value = self.buff:sub(1, last_rs_position)
                self.buff = self.buff:sub((last_rs_position + 1), -1)
            else
                ret_value = ""
            end
        else
            ret_value = self.buff
            last_chunk = true
        end
        return (ret_value)
    end
end

function BlackListParser:get_http_data(url)
    local ret_val, ret_code, ret_headers
    local is_https = url:match("^https") and true or false
    local http_module = is_https and https or http
    if http_module then
        if self.connect_timeout ~= nil then
            http_module.TIMEOUT = self.connect_timeout
        end
        local tls_opts = {}
        if is_https then
            tls_opts.verify = "peer"
            local ca_fh = self.CA_BUNDLE and io.open(self.CA_BUNDLE, "r")
            if ca_fh then
                ca_fh:close()
                tls_opts.cafile = self.CA_BUNDLE
            end
        end
        local head_req = {url = url, method = "HEAD", headers = self.http_send_headers, verify = tls_opts.verify, cafile = tls_opts.cafile}
        ret_val, ret_code, ret_headers = http_module.request(head_req)
        if ret_val and ret_code == 200 then
            local http_sink = ltn12.sink.chain(self:prepare_data(), self:chunk_buffer(), self:parser_func())
            local get_req = {url = url, sink = http_sink, headers = self.http_send_headers, verify = tls_opts.verify, cafile = tls_opts.cafile}
            ret_val, ret_code, ret_headers = http_module.request(get_req)
            self.http_codes[ret_code] = true
            if not ret_val or ret_code ~= 200 then
                ret_val = nil
                print(string.format("Connection error! (%s) URL: %s", ret_code, url))
            end
        else
            ret_val = nil
            print(string.format("Connection error! (%s) URL: %s", ret_code, url))
        end
    else
        local status_file = os.tmpname()
        local cmd = self.WGET_CMD .. self.wget_user_agent .. ' ' .. shell_quote_single(url)
            .. '; printf "%s" "$?" > ' .. shell_quote_single(status_file)
        local wget_sink = ltn12.sink.chain(self:prepare_data(), self:chunk_buffer(), self:parser_func())
        ret_val = ltn12.pump.all(ltn12.source.file(io.popen(cmd, 'r')), wget_sink)
        local wget_rc = 1
        local sf = io.open(status_file, "r")
        if sf then
            wget_rc = tonumber(sf:read("*a")) or 1
            sf:close()
        end
        os.remove(status_file)
        if wget_rc ~= 0 then
            ret_val = nil
            print(string.format("Connection error! (wget exit %s) URL: %s", tostring(wget_rc), url))
        end
    end
    return (ret_val == 1) and true or false
end

function BlackListParser:download_files(url_list)
    local ret_list = {}
    for _, url in ipairs(url_list) do
        ret_list[#ret_list + 1] = self:get_http_data(url)
    end
    local ret_val = true
    for _, i in ipairs(ret_list) do
        if not i then
            ret_val = false
            break
        end
    end
    return ret_val
end

function BlackListParser:run()
    local return_code = 0
    if self.site_encoding and self.site_encoding ~= "" then
        local t = {}
        for i in pairs(self.BLLIST_ORG_EXCLUDED_ITEMS) do
            local v = self:convert_encoding(i, self.iconv_handler_org, self.encoding, self.site_encoding)
            if v then
                t[v] = true
            end
        end
        self.BLLIST_ORG_EXCLUDED_ITEMS = t
    end
    if self:download_files(self.url) then
        if (self.fqdn_count + self.ip_count + self.cidr_count) >= self.BLLIST_MIN_ENTRIES then
            return_code = 0
        else
            return_code = 2
        end
    else
        return_code = 2
    end
    for i in pairs(self.http_codes) do
        if i ~= 200 then
            return_code = 2
            break
        end
    end
    self.buff = ""
    self.http_codes = {}
    return return_code
end


local Summarize = {
    HOSTS_LIMIT = 0,
    NETS_LIMIT = 0,
}

function Summarize:_sort_ip_list(t)
    local t2 = {}
    for k in pairs(t) do
        t2[#t2 + 1] = k
    end
    table.sort(t2, function(a, b) return it.ip_to_int(a) < it.ip_to_int(b) end)
    return t2
end

function Summarize:_group_ip_ranges(ip_list, raw_list)
    local function remove_items(start, stop)
        for i = start, stop do
            if raw_list[i] then
                raw_list[i] = nil
            else
                local item = it.int_to_ip(i)
                if raw_list[item] then
                    raw_list[item] = nil
                end
            end
        end
    end

    local start, stop, last_call
    local hosts = 1
    local i = 0
    return function()
        local ret_val
        local ip
        repeat
            i = i + 1
            ip = ip_list[i]
            if ip then
                local ip_dec = it.ip_to_int(ip)
                if stop and (stop + 1) == ip_dec then
                    hosts = hosts + 1
                else
                    if hosts > 1 and hosts >= self.HOSTS_LIMIT then
                        if raw_list then
                            remove_items(start, stop)
                        end
                        ret_val = {[1] = start, [2] = stop}
                        start = ip_dec
                        stop = ip_dec
                        hosts = 1
                        break
                    end
                    start = ip_dec
                    hosts = 1
                end
                stop = ip_dec
            elseif not last_call then
                if hosts > 1 and hosts >= self.HOSTS_LIMIT then
                    if raw_list then
                        remove_items(start, stop)
                    end
                    ret_val = {[1] = start, [2] = stop}
                    last_call = true
                    break
                end
            end
        until not ip
        return ret_val
    end
end

function Summarize:_sort_net_list(t)
    local t2 = {}
    for k, v in pairs(t) do
        local ip, pref = it.get_network_addr(k)
        t2[#t2 + 1] = {[1] = ip, [2] = pref}
    end
    table.sort(t2, function(a, b) return a[1] < b[1] end)
    return t2
end

function Summarize:_group_nets(cidr_list, raw_list)
    local function remove_items(start, stop)
        for i = start, stop, 256 do
            local item = it.int_to_ip(i) .. "/24"
            if raw_list[item] then
                raw_list[item] = nil
            end
        end
    end

    local start, stop, last_call, curr_supernet
    local nets = 1
    local i = 0
    return function()
        local ret_val
        local cidr
        repeat
            i = i + 1
            cidr = cidr_list[i]
            if cidr then
                local network_address, prefixlen
                if type(cidr) == "string" then
                    network_address, prefixlen = it.get_network_addr(cidr)
                elseif type(cidr) == "table" then
                    network_address, prefixlen = cidr[1], cidr[2]
                end
                if prefixlen == 24 then
                    local supernet = it.get_supernet({[1] = network_address, [2] = prefixlen}, 16)
                    if stop and supernet == curr_supernet and (stop + 256) == network_address then
                        nets = nets + 1
                    else
                        if nets > 1 and nets >= self.NETS_LIMIT then
                            if raw_list then
                                remove_items(start, stop)
                            end
                            ret_val = {[1] = start, [2] = stop + 255}
                            start = network_address
                            stop = network_address
                            nets = 1
                            curr_supernet = supernet
                            break
                        end
                        start = network_address
                        curr_supernet = supernet
                        nets = 1
                    end
                    stop = network_address
                end
            elseif not last_call then
                if nets > 1 and nets >= self.NETS_LIMIT then
                    if raw_list then
                        remove_items(start, stop)
                    end
                    ret_val = {[1] = start, [2] = stop + 255}
                    last_call = true
                    break
                end
            end
        until not cidr
        return ret_val
    end
end

function Summarize:_summarize_ranges(ip_iter)
    local s_range_iter
    return function()
        if s_range_iter then
            repeat
                local ip_t = s_range_iter()
                if ip_t then
                    return ip_t
                end
            until not ip_t
        end
        local ip_range = ip_iter()
        if ip_range then
            s_range_iter = it.summarize_address_range(ip_range[1], ip_range[2])
            if s_range_iter then
                repeat
                    local ip_t = s_range_iter()
                    if ip_t then
                        return ip_t
                    end
                until not ip_t
            end
        else
            return
        end
    end
end

function Summarize:summarize_ip_ranges(ip_list, modify_raw_list)
    local summ_iter = self:_summarize_ranges(
        self:_group_ip_ranges(self:_sort_ip_list(ip_list), modify_raw_list and ip_list)
    )
    return function()
        repeat
            local ip_t = summ_iter()
            if ip_t and ip_t[2] == 32 then
                if modify_raw_list then
                    ip_list[it.int_to_ip(ip_t[1])] = true
                end
            else
                return ip_t
            end
        until not ip_t
    end
end

function Summarize:summarize_nets(cidr_list, modify_raw_list)
    return self:_summarize_ranges(
        self:_group_nets(self:_sort_net_list(cidr_list), modify_raw_list and cidr_list)
    )
end


local OptimizeConfig = Class(Config, {
    parsers_list = {},
})

function OptimizeConfig:new(t)
    -- extended instance constructor
    local instance = self(t)
    instance.parsers_list = instance.parsers_list or self.parsers_list
    instance.cidr_count = 0
    instance.cidr_table = {}
    instance.ip_subnet_table = {}
    instance.ip_records_count = 0
    instance.ip_table = {}
    instance.sld_table = {}
    instance.fqdn_records_count = 0
    instance.fqdn_table = {}
    return instance
end

function OptimizeConfig:_exclude_nets()
    local ip_table = {}
    for ip, subnet in pairs(self.ip_table) do
        if not self:check_cidr_overlap_ip(ip) then
            ip_table[ip] = subnet
        end
    end
    self.ip_table = ip_table
    local cidr_table = {}
    for net in pairs(self.cidr_table) do
        if not self:check_cidr_overlap_net(net) then
            cidr_table[net] = true
        end
    end
    self.cidr_table = cidr_table
end

function OptimizeConfig:_remove_subdomains()
    local tld_table = {}
    for fqdn, sld in pairs(self.fqdn_table) do
        if not tld_table[sld] then
            tld_table[sld] = {}
        end
        tld_table[sld][fqdn] = true
    end
    for _, v in pairs(tld_table) do
        for i in pairs(v) do
            if self.fqdn_table[i] then
                for j in pairs(v) do
                    if (j ~= i) and (#j > #i) and j:sub(-(#i + 1)) == "." .. i then
                        self.fqdn_table[j] = nil
                    end
                end
            end
        end
    end
end

function OptimizeConfig:_optimize_fqdn_table()
    local optimized_table = {}
    for fqdn, sld in pairs(self.fqdn_table) do
        local key_value = fqdn
        if (not self.fqdn_table[sld] or fqdn == sld) and self.sld_table[sld] then
            if (self.BLLIST_SD_LIMIT and self.BLLIST_SD_LIMIT > 0 and not self.BLLIST_GR_EXCLUDED_SLD_PATTERNS[sld] and not self:check_sld_masks(sld)) and self.sld_table[sld] >= self.BLLIST_SD_LIMIT then
                key_value = sld
                self.sld_table[sld] = nil
            end
            optimized_table[key_value] = true
            self.fqdn_records_count = self.fqdn_records_count + 1
        end
    end
    self.fqdn_table = optimized_table
end

function OptimizeConfig:_optimize_ip_table()
    local optimized_table = {}
    for ipaddr, subnet in pairs(self.ip_table) do
        if self.ip_subnet_table[subnet] then
            if self.BLLIST_IP_LIMIT and self.BLLIST_IP_LIMIT > 0
                and self.ip_subnet_table[subnet] >= self.BLLIST_IP_LIMIT and self:can_group_subnet(subnet) then
                self.cidr_table[string.format("%s0/24", subnet)] = true
                self.ip_subnet_table[subnet] = nil
                self.cidr_count = self.cidr_count + 1
            else
                optimized_table[ipaddr] = true
                self.ip_records_count = self.ip_records_count + 1
            end
        end
    end
    self.ip_table = optimized_table
end

function OptimizeConfig:_group_ip_ranges()
    for i in Summarize:summarize_ip_ranges(self.ip_table, true) do
        self.cidr_table[string.format("%s/%s", it.int_to_ip(i[1]), i[2])] = true
    end
end

function OptimizeConfig:_group_cidr_ranges()
    for i in Summarize:summarize_nets(self.cidr_table, true) do
        self.cidr_table[string.format("%s/%s", it.int_to_ip(i[1]), i[2])] = true
    end
end

function OptimizeConfig:_union(t1, t2)
    local new_items = 0
    for k, v in pairs(t2) do
        if t1[k] == nil then
            t1[k] = v
            new_items = new_items + 1
        end
    end
    return new_items
end

function OptimizeConfig:_union_sum(t1, t2)
    for k, v in pairs(t2) do
        t1[k] = (t1[k] or 0) + v
    end
end

function OptimizeConfig:optimize()
    local sld_capped = {}
    local ip_subnet_capped = {}
    for _, i in ipairs(self.parsers_list) do
        self:_union(self.cidr_table, i.cidr_table)
        self:_union(self.ip_table, i.ip_table)
        self:_union(self.fqdn_table, i.fqdn_table)
        if i.sld_capped then
            self:_union(sld_capped, i.sld_capped)
        end
        if i.ip_subnet_capped then
            self:_union(ip_subnet_capped, i.ip_subnet_capped)
        end
    end
    if self.BLLIST_CIDR_EXCLUDED_ENABLE then
        self:_exclude_nets()
    end
    self:_remove_subdomains()
    self.ip_subnet_table = {}
    for _, subnet in pairs(self.ip_table) do
        self.ip_subnet_table[subnet] = (self.ip_subnet_table[subnet] or 0) + 1
    end
    if self.BLLIST_IP_LIMIT and self.BLLIST_IP_LIMIT > 0 then
        for subnet in pairs(ip_subnet_capped) do
            if self.ip_subnet_table[subnet] and self.ip_subnet_table[subnet] < self.BLLIST_IP_LIMIT then
                self.ip_subnet_table[subnet] = self.BLLIST_IP_LIMIT
            end
        end
    end
    self.sld_table = {}
    for _, sld in pairs(self.fqdn_table) do
        self.sld_table[sld] = (self.sld_table[sld] or 0) + 1
    end
    if self.BLLIST_SD_LIMIT and self.BLLIST_SD_LIMIT > 0 then
        for sld in pairs(sld_capped) do
            if self.sld_table[sld] and self.sld_table[sld] < self.BLLIST_SD_LIMIT then
                self.sld_table[sld] = self.BLLIST_SD_LIMIT
            end
        end
    end
    self:_optimize_fqdn_table()
    self:_optimize_ip_table()
    if self.BLLIST_SUMMARIZE_IP then
        self:_group_ip_ranges()
    end
    if self.BLLIST_SUMMARIZE_CIDR then
        self:_group_cidr_ranges()
    end
end


local WriteConfigFiles = Class(Config, {})

function WriteConfigFiles:new(t)
    -- extended instance constructor
    local instance = self(t)
    instance.cidr_count = 0
    instance.ip_count = 0
    instance.fqdn_count = 0
    return instance
end

function WriteConfigFiles:write_ipset_config(ip_table, cidr_table)
    local tmp_file = self.IP_DATA_FILE .. ".tmp"
    local file_handler = assert(io.open(tmp_file, "w"), "Could not open nftset config")
    for _, v in ipairs({ self.NFTSET_CIDR, self.NFTSET_IP }) do
        file_handler:write(string.format("flush set %s %s\n", self.NFT_TABLE, v))
    end
    file_handler:write(
        string.format("table %s {\n%s", self.NFT_TABLE, self.NFTSET_CIDR_STRING_MAIN)
    )
    local c = 0
    if next(cidr_table) then
        file_handler:write("elements={")
        for cidr in pairs(cidr_table) do
            file_handler:write(string.format("%s,", cidr))
            c = c + 1
        end
        file_handler:write("};")
    end
    self.cidr_count = c
    file_handler:write(
        string.format("}\n%s", self.NFTSET_IP_STRING_MAIN)
    )
    local i = 0
    if next(ip_table) then
        file_handler:write("elements={")
        for ipaddr in pairs(ip_table) do
            file_handler:write(string.format("%s,", ipaddr))
            i = i + 1
        end
        file_handler:write("};")
    end
    self.ip_count = i
    file_handler:write("}\n}\n")
    file_handler:close()
    assert(os.rename(tmp_file, self.IP_DATA_FILE), "Could not replace nftset config")
end

function WriteConfigFiles:write_dnsmasq_config(fqdn_table)
    local tmp_file = self.DNSMASQ_DATA_FILE .. ".tmp"
    local file_handler = assert(io.open(tmp_file, "w"), "Could not open dnsmasq config")
    local i = 0
    for fqdn in pairs(fqdn_table) do
        if self.BLLIST_ALT_NSLOOKUP then
            file_handler:write(string.format("server=/%s/%s\n", fqdn, self.BLLIST_ALT_DNS_ADDR))
        end
        file_handler:write(string.format("nftset=/%s/%s#%s\n", fqdn, self.NFT_TABLE_DNSMASQ, self.NFTSET_DNSMASQ))
        i = i + 1
    end
    self.fqdn_count = i
    file_handler:close()
    assert(os.rename(tmp_file, self.DNSMASQ_DATA_FILE), "Could not replace dnsmasq config")
end

function WriteConfigFiles:write_update_status_file()
    local tmp_file = self.UPDATE_STATUS_FILE .. ".tmp"
    local file_handler = assert(io.open(tmp_file, "w"), "Could not open 'update_status' file")
    file_handler:write(string.format("%d %d %d", self.cidr_count, self.ip_count, self.fqdn_count))
    file_handler:close()
    assert(os.rename(tmp_file, self.UPDATE_STATUS_FILE), "Could not replace 'update_status' file")
end

-- Parser subclasses

local function ip_parser_func(self)
    return function(chunk)
        if chunk and chunk ~= "" then
            for ip_string in chunk:gmatch(self.ip_string_pattern) do
                self:ip_value_processing(ip_string)
            end
        end
        return true
    end
end

local function fqdn_parser_func(self, ip_str, fqdn_str)
    if fqdn_str ~= nil and #fqdn_str > 0 and not fqdn_str:match("^" .. self.ip_pattern .. "$") then
        if self:fqdn_value_processing(fqdn_str) then
            return true
        end
    end
    self:ip_value_processing(ip_str)
end

    -- rublacklist.net

local function extract_json_string_field(entry, key)
    local _, pos = entry:find('"' .. key .. '"%s*:%s*"')
    if not pos then
        return ""
    end
    local buf = {}
    local escaped = false
    for idx = pos + 1, #entry do
        local ch = entry:sub(idx, idx)
        if escaped then
            buf[#buf + 1] = ch
            escaped = false
        elseif ch == "\\" then
            escaped = true
        elseif ch == '"' then
            return table.concat(buf)
        else
            buf[#buf + 1] = ch
        end
    end
    return ""
end

local rbl_separator = '"appearDate"'

local function iter_rbl_records(chunk)
    local pos = 1
    return function()
        if not chunk or pos > #chunk then
            return nil
        end
        local s, e = chunk:find(rbl_separator, pos, true)
        if s then
            local rec = chunk:sub(pos, s - 1)
            pos = e + 1
            return rec
        else
            local rec = chunk:sub(pos)
            pos = #chunk + 1
            return rec
        end
    end
end

local Rbl = Class(BlackListParser, {
    url = Config.RBL_ALL_URL,
    records_separator = rbl_separator,
})

function Rbl:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for rec in iter_rbl_records(chunk) do
                local domains_raw = rec:match('"domains"%s*:%s*%[(.-)%]')
                local ip_str = rec:match('"ips"%s*:%s*%[([a-fA-F0-9/.:",%s]*)%]')
                if domains_raw or ip_str then
                    local org_str = extract_json_string_field(rec, "name")
                    if org_str == "" or not self:org_value_processing(org_str) then
                        local matched = false
                        if domains_raw then
                            for fqdn_str in domains_raw:gmatch('"([^"]+)"') do
                                if #fqdn_str > 0 and not fqdn_str:match("^" .. self.ip_pattern .. "$") and self:fqdn_value_processing(fqdn_str) then
                                    matched = true
                                end
                            end
                        end
                        if not matched and ip_str then
                            self:ip_value_processing(ip_str)
                        end
                    end
                end
            end
        end
        return true
    end
end

local RblFQDN = Class(Rbl, {
})

function RblFQDN:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for rec in iter_rbl_records(chunk) do
                local domains_raw = rec:match('"domains"%s*:%s*%[(.-)%]')
                if domains_raw then
                    local org_str = extract_json_string_field(rec, "name")
                    if org_str == "" or not self:org_value_processing(org_str) then
                        for fqdn_str in domains_raw:gmatch('"([^"]+)"') do
                            fqdn_parser_func(self, nil, fqdn_str)
                        end
                    end
                end
            end
        end
        return true
    end
end

local RblIp = Class(Rbl, {
})

function RblIp:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for rec in iter_rbl_records(chunk) do
                local ip_str = rec:match('"ips"%s*:%s*%[([a-fA-F0-9/.:",%s]*)%]')
                if ip_str then
                    local org_str = extract_json_string_field(rec, "name")
                    if org_str == "" or not self:org_value_processing(org_str) then
                        self:ip_value_processing(ip_str)
                    end
                end
            end
        end
        return true
    end
end

local RblDPI = Class(BlackListParser, {
    url = Config.RBL_DPI_URL,
    BLLIST_MIN_ENTRIES = 0,
    records_separator = '%]',
})

function RblDPI:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for fqdn_list in chunk:gmatch('"domains"%s*:%s*%[(.-)%]') do
                for fqdn_str in fqdn_list:gmatch('"([^"]+)"') do
                    self:fqdn_value_processing(fqdn_str)
                end
            end
        end
        return true
    end
end

    -- zapret-info

local Zi = Class(BlackListParser, {
    url = Config.ZI_ALL_URL,
    site_encoding = Config.ZI_ENCODING,
})

-- for https://raw.githubusercontent.com/zapret-info/z-i/master/dump.csv.gz
-- lua-lzlib --
--[[
function Zi:prepare_data()
    local curr_chunk
    local stream = zlib.inflate({
        read = function(self, consume)
            return curr_chunk
        end,
    })
    return function(chunk)
        if chunk then
            curr_chunk = chunk
            return (stream:read(2048)) or ""
        end
        stream:close()
        return nil
    end
end
--]]
-- lua-zlib --
--[[
function Zi:prepare_data()
    local stream = zlib.inflate()
    return function(chunk)
        if chunk then
            local inflated, eos = stream(chunk)
            if eos then
                stream = zlib.inflate()
            end
            return inflated
        end
        return nil
    end
end
--]]

function Zi:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for ip_str, fqdn_str, org_str in chunk:gmatch("([^;]-);([^;]-);[^;]-;([^;]-);.-" .. self.records_separator) do
                if org_str == "" or not self:org_value_processing(org_str) then
                    fqdn_parser_func(self, ip_str, fqdn_str)
                end
            end
        end
        return true
    end
end

local ZiFQDN = Class(Zi, {
})

function ZiFQDN:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for fqdn_str, org_str in chunk:gmatch("[^;]-;([^;]-);[^;]-;([^;]-);.-" .. self.records_separator) do
                if org_str == "" or not self:org_value_processing(org_str) then
                    fqdn_parser_func(self, nil, fqdn_str)
                end
            end
        end
        return true
    end
end

local ZiIp = Class(Zi, {
})

function ZiIp:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for ip_str, org_str in chunk:gmatch("([^;]-);[^;]-;[^;]-;([^;]-);.-" .. self.records_separator) do
                if org_str == "" or not self:org_value_processing(org_str) then
                    self:ip_value_processing(ip_str)
                end
            end
        end
        return true
    end
end

    -- antifilter

local Af = Class(BlackListParser, {
    url = Config.AF_FQDN_URL,
})

function Af:parser_func()
    local entry_pattern = "((.-))" .. self.records_separator
    return function(chunk)
        if chunk and chunk ~= "" then
            for fqdn_str, ip_str in chunk:gmatch(entry_pattern) do
                fqdn_parser_func(self, ip_str, fqdn_str)
            end
        end
        return true
    end
end

local AfIpFull = Class(BlackListParser, {
    url = Config.AF_IP_FULL_URL,
    ip_string_pattern = "(.-)\n",
})

function AfIpFull:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            chunk = chunk:gsub("/32", "")
            for ip_string in chunk:gmatch(self.ip_string_pattern) do
                self:ip_value_processing(ip_string)
            end
        end
        return true
    end
end

local AfIp = Class(BlackListParser, {
    url = Config.AF_IP_URL,
    ip_string_pattern = "(.-)\n",
    parser_func = ip_parser_func,
})

local AfNet = Class(BlackListParser, {
    url = Config.AF_NET_URL,
    BLLIST_MIN_ENTRIES = 0,
    ip_string_pattern = "(.-)\n",
    parser_func = ip_parser_func,
})

    -- fz139

local Fz = Class(BlackListParser, {
    url = Config.FZ_URL,
    site_encoding = Config.FZ_ENCODING,
    records_separator = "</content>",
})

function Fz:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for entry in chunk:gmatch("(.-)" .. self.records_separator) do
                local org_str = entry:match('org="(.-)"')
                if org_str == "" or not self:org_value_processing(org_str) then
                    local fqdn_str = entry:match("<domain><%!%[CDATA%[(.-)%]%]></domain>")
                    if fqdn_str ~= nil and #fqdn_str > 0 and not fqdn_str:match("^" .. self.ip_pattern .. "$") and self:fqdn_value_processing(fqdn_str) then
                    else
                        for ip_str in entry:gmatch("<ip>(.-)</ip>") do
                            self:ip_value_processing(ip_str)
                        end
                        for ip_str in entry:gmatch("<ipSubnet>(.-)</ipSubnet>") do
                            self:ip_value_processing(ip_str)
                        end
                    end
                end
            end
        end
        return true
    end
end

local FzFQDN = Class(Fz, {
})

function FzFQDN:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for entry in chunk:gmatch("(.-)" .. self.records_separator) do
                local org_str = entry:match('org="(.-)"')
                if org_str == "" or not self:org_value_processing(org_str) then
                    local fqdn_str = entry:match("<domain><%!%[CDATA%[(.-)%]%]></domain>")
                    if fqdn_str ~= nil and #fqdn_str > 0 and not fqdn_str:match("^" .. self.ip_pattern .. "$") then
                        self:fqdn_value_processing(fqdn_str)
                    end
                end
            end
        end
        return true
    end
end

local FzIp = Class(Fz, {
})

function FzIp:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            for entry in chunk:gmatch("(.-)" .. self.records_separator) do
                local org_str = entry:match('org="(.-)"')
                if org_str == "" or not self:org_value_processing(org_str) then
                    for ip_str in entry:gmatch("<ip>(.-)</ip>") do
                        self:ip_value_processing(ip_str)
                    end
                    for ip_str in entry:gmatch("<ipSubnet>(.-)</ipSubnet>") do
                        self:ip_value_processing(ip_str)
                    end
                end
            end
        end
        return true
    end
end

    -- ruantiblock

local Ra = Class(BlackListParser, {
    url_ipset = Config.DL_IPSET_URL,
    url_dnsmasq = Config.DL_DMASK_URL,
    url_stat = Config.DL_STAT_URL,
})

function Ra:download_config(url, file)
    local ret_val = false
    self.current_file = file
    self.current_file_handler = nil
    if self:download_files(url) then
        ret_val = true
    end
    if self.current_file_handler then
        self.current_file_handler:close()
    end
    self.current_file_handler = nil
    self.current_file = nil
    return ret_val
end

function Ra:chunk_buffer()
    return function(chunk)
        return chunk
    end
end

function Ra:parser_func()
    return function(chunk)
        if chunk and chunk ~= "" then
            if not self.current_file_handler and self.current_file then
                self.current_file_handler = assert(io.open(self.current_file, "w"), "Could not open file")
            end
            if self.current_file_handler then
                self.current_file_handler:write(chunk)
            end
        end
        return true
    end
end

function Ra:run()
    local return_code = 1
    local ip_tmp = self.IP_DATA_FILE .. ".tmp"
    local dns_tmp = self.DNSMASQ_DATA_FILE .. ".tmp"
    local stat_tmp = self.UPDATE_STATUS_FILE .. ".tmp"
    os.remove(ip_tmp)
    os.remove(dns_tmp)
    os.remove(stat_tmp)
    if self:download_config(self.url_ipset, ip_tmp) then
        if self:download_config(self.url_dnsmasq, dns_tmp) then
            if self:download_config(self.url_stat, stat_tmp) then
                return_code = 0
            end
        end
    end
    for i in pairs(self.http_codes) do
        if i ~= 200 then
            return_code = 2
            break
        end
    end
    if return_code == 0 then
        local ok_ip = os.rename(ip_tmp, self.IP_DATA_FILE)
        local ok_dns = ok_ip and os.rename(dns_tmp, self.DNSMASQ_DATA_FILE)
        local ok_stat = ok_dns and os.rename(stat_tmp, self.UPDATE_STATUS_FILE)
        if not ok_stat then
            return_code = 2
            os.remove(ip_tmp)
            os.remove(dns_tmp)
            os.remove(stat_tmp)
        end
    else
        os.remove(ip_tmp)
        os.remove(dns_tmp)
        os.remove(stat_tmp)
    end
    self.http_codes = {}
    return return_code
end

----------------------------- Main section ------------------------------

local parsers_table = {
    ["ip"] = {
        ["rublacklist"] = {RblIp}, ["zapret-info"] = {ZiIp},
        ["antifilter"] = {AfIpFull, AfNet}, ["fz"] = {FzIp}, ["ruantiblock"] = {Ra},
    },
    ["fqdn"] = {
        ["rublacklist"] = {Rbl, RblDPI}, ["zapret-info"] = {Zi},
        ["antifilter"] = {Af, AfNet}, ["fz"] = {Fz}, ["ruantiblock"] = {Ra},
    },
    ["fqdn-only"] = {
        ["rublacklist"] = {RblFQDN, RblDPI}, ["zapret-info"] = {ZiFQDN},
        ["antifilter"] = {Af}, ["fz"] = {FzFQDN}, ["ruantiblock"] = {Ra},
    },
}

local ret_list = {}
local parser_classes = parsers_table[Config.BLLIST_MODE] and parsers_table[Config.BLLIST_MODE][Config.BLLIST_SOURCE]
if parser_classes then
    local parser_instances = {}
    for _, i in ipairs(parser_classes) do
        parser_instances[#parser_instances + 1] = i:new()
    end
    for _, i in ipairs(parser_instances) do
        ret_list[i:run()] = true
    end
    local return_sum = 0
    for i, _ in pairs(ret_list) do
        return_sum = return_sum + i
    end
    if return_sum == 0 and Config.BLLIST_SOURCE ~= "ruantiblock" then
        local oc_obj = OptimizeConfig:new({parsers_list = parser_instances})
        oc_obj:optimize()
        local write_cfg_obj = WriteConfigFiles:new()
        write_cfg_obj:write_dnsmasq_config(oc_obj.fqdn_table)
        write_cfg_obj:write_ipset_config(oc_obj.ip_table, oc_obj.cidr_table)
        write_cfg_obj:write_update_status_file()
    end
else
    error("Wrong configuration! (Config.BLLIST_MODE, Config.BLLIST_SOURCE)")
end
os.exit(ret_list[1] and 1 or (ret_list[2] and 2 or 0))
