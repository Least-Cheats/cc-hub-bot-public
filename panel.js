const {
  ActionRowBuilder,
  ButtonBuilder,
  ButtonStyle,
  EmbedBuilder,
} = require("discord.js");

function panelEmbed() {
  return new EmbedBuilder()
    .setColor(0x5865f2)
    .setTitle("CC Hub")
    .setDescription("Press **Get Script** for the current loadstring.")
    .setFooter({ text: "CC Hub · Script" });
}

function panelRows() {
  return [
    new ActionRowBuilder().addComponents(
      new ButtonBuilder()
        .setCustomId("hub_script")
        .setLabel("Get Script")
        .setEmoji("📜")
        .setStyle(ButtonStyle.Primary)
    ),
  ];
}

module.exports = { panelEmbed, panelRows };
