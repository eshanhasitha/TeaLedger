import http from 'node:http'
import https from 'node:https'
import tls from 'node:tls'
import type { Duplex } from 'node:stream'
import react, { reactCompilerPreset } from '@vitejs/plugin-react'
import babel from '@rolldown/plugin-babel'
import tailwindcss from '@tailwindcss/vite'
import { defineConfig, loadEnv } from 'vite'

/**
 * Custom HTTPS agent that tunnels connections through an HTTP/HTTPS proxy
 * when HTTPS_PROXY / HTTP_PROXY is configured in the environment.
 */
class HttpConnectProxyAgent extends https.Agent {
  private readonly proxyUrl: URL

  constructor(proxyUrlString: string) {
    super({ keepAlive: false })
    this.proxyUrl = new URL(proxyUrlString)
  }

  override createConnection(
    options: https.RequestOptions,
    callback: (err: Error | null, socket?: Duplex) => void
  ): Duplex {
    const targetHost = options.host || options.hostname || 'localhost'
    const targetPort = Number(options.port) || 443
    const servername = (options as tls.ConnectionOptions).servername || targetHost

    const headers: Record<string, string> = {
      Host: `${targetHost}:${targetPort}`,
    }

    if (this.proxyUrl.username || this.proxyUrl.password) {
      const creds = Buffer.from(
        `${decodeURIComponent(this.proxyUrl.username)}:${decodeURIComponent(this.proxyUrl.password)}`
      ).toString('base64')
      headers['Proxy-Authorization'] = `Basic ${creds}`
    }

    const proxyReq = http.request({
      host: this.proxyUrl.hostname,
      port: Number(this.proxyUrl.port) || 80,
      method: 'CONNECT',
      path: `${targetHost}:${targetPort}`,
      headers,
    })

    let settled = false
    const done = (err: Error | null, sock?: Duplex) => {
      if (settled) return
      settled = true
      callback(err, sock)
    }

    proxyReq.on('connect', (res, socket) => {
      if (res.statusCode !== 200) {
        socket.destroy()
        done(new Error(`Proxy CONNECT failed with status ${res.statusCode ?? 'unknown'}`))
        return
      }

      const tlsSocket = tls.connect(
        {
          socket,
          servername,
        },
        () => done(null, tlsSocket)
      )

      tlsSocket.on('error', (err) => done(err))
    })

    proxyReq.on('error', (err) => done(err))
    proxyReq.end()

    return undefined as unknown as Duplex
  }
}

function createProxyAgent(targetUrl: string): https.Agent | undefined {
  if (!targetUrl.startsWith('https://')) return undefined
  if (targetUrl.includes('localhost') || targetUrl.includes('127.0.0.1')) return undefined

  const proxyUrl =
    process.env.HTTPS_PROXY ||
    process.env.https_proxy ||
    process.env.HTTP_PROXY ||
    process.env.http_proxy

  if (!proxyUrl) return undefined
  return new HttpConnectProxyAgent(proxyUrl)
}

// https://vite.dev/config/
export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '')
  const renderPort = env.RENDER === 'true' ? Number(env.PORT || 10000) : undefined
  const apiTarget =
    env.VITE_PROXY_TARGET ||
    'https://tealedger-api.orangebush-4c18625b.indonesiacentral.azurecontainerapps.io'
  const proxyAgent = createProxyAgent(apiTarget)

  return {
    plugins: [
      react(),
      babel({ presets: [reactCompilerPreset()] }),
      tailwindcss(),
    ],
    server: {
      host: renderPort === undefined ? undefined : '0.0.0.0',
      port: renderPort,
      strictPort: renderPort !== undefined,
      allowedHosts: env.RENDER_EXTERNAL_HOSTNAME ? [env.RENDER_EXTERNAL_HOSTNAME] : undefined,
      proxy: {
        '/api': {
          target: apiTarget,
          changeOrigin: true,
          secure: true,
          ...(proxyAgent ? { agent: proxyAgent } : {}),
        },
      },
    },
  }
})
