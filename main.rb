#!/usr/bin/env ruby

require 'webrick'
require 'net/http'
require 'uri'
require 'fileutils'

UPSTREAM_HOST = ENV['UPSTREAM_HOST']
abort 'UPSTREAM_HOST is not provided' if UPSTREAM_HOST.to_s.empty?

STATIC_ROOT = ENV.fetch 'STATIC_ROOT', 'www'
BASE_URL = ENV.fetch 'BASE_URL', '/i-am-so-happy'
PORT = ENV.fetch('PORT', '13839').to_i

server = WEBrick::HTTPServer.new(
	Port: PORT,
	DocumentRoot: STATIC_ROOT,
	BindAddress: '0.0.0.0',
)

server.mount_proc '/' do |req, res|
	file_path = req.path.sub BASE_URL, ''
	path = File.join STATIC_ROOT, file_path
	if Dir.exist? path
		res.status = 404
	elsif File.exist? path
		res.body = File.binread path
		res.status = 200
		res['Content-Type'] = 'application/octet-stream'
	else
		uri = URI::HTTP.build host: UPSTREAM_HOST, path: file_path, query: req.query_string
		res.body = body = Net::HTTP.get uri
		res.status = 200
		res['Content-Type'] = 'application/octet-stream'

		FileUtils.mkdir_p File.dirname path
		File.binwrite path, body
	end
end

trap('INT') { server.shutdown }
server.start
