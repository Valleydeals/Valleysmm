import { Client } from "pg";

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    // Database connection test
    if (url.pathname === "/api/health") {
      if (request.method !== "GET") {
        return Response.json(
          { success: false, message: "Method not allowed" },
          { status: 405 }
        );
      }

      let client;

      try {
        client = new Client({
          connectionString: env.HYPERDRIVE.connectionString
        });

        await client.connect();

        await client.query("SELECT 1");

        return Response.json({
          success: true,
          message: "ValleySMM database connected successfully"
        }, {
          headers: {
            "Cache-Control": "no-store"
          }
        });

      } catch (error) {
        console.error("Database connection failed:", error.message);

        return Response.json({
          success: false,
          message: "Database connection failed"
        }, {
          status: 500,
          headers: {
            "Cache-Control": "no-store"
          }
        });

      } finally {
        if (client) {
          await client.end().catch(error => {
            console.error("Database client close failed:", error.message);
          });
        }
      }
    }

    // Unknown API routes
    if (url.pathname.startsWith("/api/")) {
      return Response.json({
        success: false,
        message: "API endpoint not found"
      }, { status: 404 });
    }

    // Serve website files
    return env.ASSETS.fetch(request);
  }
};
