require("dotenv").config();
const http = require("http");
const {
  Client,
  GatewayIntentBits,
  Partials,
  EmbedBuilder,
  PermissionFlagsBits,
  ChannelType,
  PermissionsBitField,
} = require("discord.js");
const { panelEmbed, panelRows, ticketPanelEmbed, ticketPanelRows, closeTicketRow } = require("./panel");

const TOKEN = process.env.DISCORD_TOKEN;
const SCRIPT_URL = process.env.SCRIPT_URL || "Script not configured.";
const PANEL_CHANNEL_ID = process.env.PANEL_CHANNEL_ID;
const TICKET_CATEGORY_ID = process.env.TICKET_CATEGORY_ID || "1585490635744608306";
const STAFF_ROLE_IDS = (process.env.STAFF_ROLE_IDS || "1585490411563262012,1585490421570867250,1585490447508181072,1585490456542711839").split(",").map(s => s.trim()).filter(Boolean);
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

async function createTicket(interaction) {
  const guild = interaction.guild;
  const user = interaction.user;
  const existing = guild.channels.cache.find(c => c.topic === `ticket-${user.id}`);
  if (existing) {
    return interaction.reply({ content: `You already have a ticket: ${existing}`, ephemeral: true });
  }

  const overwrites = [
    { id: guild.id, deny: [PermissionsBitField.Flags.ViewChannel] },
    { id: user.id, allow: [PermissionsBitField.Flags.ViewChannel, PermissionsBitField.Flags.SendMessages, PermissionsBitField.Flags.ReadMessageHistory] },
    { id: client.user.id, allow: [PermissionsBitField.Flags.ViewChannel, PermissionsBitField.Flags.SendMessages, PermissionsBitField.Flags.ManageChannels] },
  ];
  for (const rid of STAFF_ROLE_IDS) {
    overwrites.push({
      id: rid,
      allow: [PermissionsBitField.Flags.ViewChannel, PermissionsBitField.Flags.SendMessages, PermissionsBitField.Flags.ReadMessageHistory],
    });
  }

  const channel = await guild.channels.create({
    name: `ticket-${user.username}`.toLowerCase().replace(/[^a-z0-9-]/g, "").slice(0, 90) || `ticket-${user.id}`,
    type: ChannelType.GuildText,
    parent: TICKET_CATEGORY_ID,
    topic: `ticket-${user.id}`,
    permissionOverwrites: overwrites,
  });

  await channel.send({
    content: `${user} — staff will assist you shortly.`,
    embeds: [
      new EmbedBuilder()
        .setColor(0x57f287)
        .setTitle("Ticket Opened")
        .setDescription(`Opened by ${user}\nDescribe your issue below.`)
        .setFooter({ text: "Close with the button when done" }),
    ],
    components: closeTicketRow(),
  });

  return interaction.reply({ content: `Ticket created: ${channel}`, ephemeral: true });
}

client.on("interactionCreate", async (interaction) => {
  try {
    if (interaction.isChatInputCommand()) {
      if (interaction.commandName === "panel") {
        if (!interaction.memberPermissions?.has(PermissionFlagsBits.ManageGuild)) {
          return interaction.reply({ content: "Staff only.", ephemeral: true });
        }
        return interaction.reply({ embeds: [panelEmbed()], components: panelRows() });
      }
      if (interaction.commandName === "ticketpanel") {
        if (!interaction.memberPermissions?.has(PermissionFlagsBits.ManageGuild)) {
          return interaction.reply({ content: "Staff only.", ephemeral: true });
        }
        return interaction.reply({ embeds: [ticketPanelEmbed()], components: ticketPanelRows() });
      }
    }

    if (interaction.isButton()) {
      if (interaction.customId === "hub_script") {
        // plain text so mobile long-press copies cleanly
        return interaction.reply({
          content: SCRIPT_URL,
          ephemeral: true,
        });
      }
      if (interaction.customId === "open_ticket") {
        return createTicket(interaction);
      }
      if (interaction.customId === "close_ticket") {
        const ch = interaction.channel;
        if (!ch || !ch.topic || !ch.topic.startsWith("ticket-")) {
          return interaction.reply({ content: "Not a ticket channel.", ephemeral: true });
        }
        await interaction.reply({ content: "Closing ticket..." });
        setTimeout(() => ch.delete().catch(() => null), 2000);
      }
    }
  } catch (err) {
    console.error(err);
    if (interaction.isRepliable() && !interaction.replied && !interaction.deferred) {
      await interaction.reply({ content: "Something broke.", ephemeral: true }).catch(() => null);
    }
  }
});

const fs = require("fs");
const path = require("path");
const SCRIPT_PATH = path.join(__dirname, "script.lua");
let SCRIPT_BODY = "";
try {
  SCRIPT_BODY = fs.readFileSync(SCRIPT_PATH, "utf8");
  console.log("script loaded", SCRIPT_BODY.length);
} catch (e) {
  console.warn("script.lua missing:", e.message);
}

http.createServer((req, res) => {
  const url = req.url.split("?")[0];
  if (url === "/script.lua" || url === "/s") {
    if (!SCRIPT_BODY) {
      res.writeHead(404, { "Content-Type": "text/plain" });
      return res.end("missing");
    }
    res.writeHead(200, {
      "Content-Type": "text/plain; charset=utf-8",
      "Cache-Control": "no-store",
    });
    return res.end(SCRIPT_BODY);
  }
  res.writeHead(200, { "Content-Type": "text/plain" });
  res.end("ok");
}).listen(PORT, () => {
  console.log("listening on", PORT);
});

client.login(TOKEN);
