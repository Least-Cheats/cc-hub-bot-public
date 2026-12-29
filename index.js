require("dotenv").config();
const http = require("http");
const {
  Client,
  GatewayIntentBits,
  Partials,
  EmbedBuilder,
  PermissionFlagsBits,
} = require("discord.js");
const { panelEmbed, panelRows } = require("./panel");

const TOKEN = process.env.DISCORD_TOKEN;
const SCRIPT_URL = process.env.SCRIPT_URL || "Script not configured.";
const PANEL_CHANNEL_ID = process.env.PANEL_CHANNEL_ID;
const PORT = process.env.PORT || 10000;

if (!TOKEN) {
  console.error("Missing DISCORD_TOKEN");
  process.exit(1);
}

const client = new Client({
  intents: [GatewayIntentBits.Guilds, GatewayIntentBits.GuildMessages],
  partials: [Partials.Channel],
});

client.once("ready", async () => {
  console.log(`Logged in as ${client.user.tag}`);
  if (PANEL_CHANNEL_ID) {
    try {
      const ch = await client.channels.fetch(PANEL_CHANNEL_ID);
      if (ch && ch.isTextBased()) {
        await ch.send({ embeds: [panelEmbed()], components: panelRows() });
        console.log("Panel posted");
      }
    } catch (e) {
      console.warn("Panel auto-post failed:", e.message);
    }
  }
});

client.on("interactionCreate", async (interaction) => {
  try {
    if (interaction.isChatInputCommand() && interaction.commandName === "panel") {
      if (!interaction.memberPermissions?.has(PermissionFlagsBits.ManageGuild)) {
        return interaction.reply({ content: "Staff only.", ephemeral: true });
      }
      return interaction.reply({ embeds: [panelEmbed()], components: panelRows() });
    }

    if (interaction.isButton() && interaction.customId === "hub_script") {
      return interaction.reply({
        content: "```lua\n" + SCRIPT_URL + "\n```",
        ephemeral: true,
      });
    }
  } catch (err) {
    console.error(err);
    if (interaction.isRepliable() && !interaction.replied) {
      await interaction.reply({ content: "Something broke.", ephemeral: true }).catch(() => null);
    }
  }
});

http.createServer((req, res) => {
  res.writeHead(200, { "Content-Type": "text/plain" });
  res.end("ok");
}).listen(PORT, () => {
  console.log("listening on", PORT);
});

client.login(TOKEN);
