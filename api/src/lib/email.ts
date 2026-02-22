type SendPasswordResetEmailInput = {
  resendApiKey: string;
  fromEmail: string;
  toEmail: string;
  resetUrl: string;
  displayName?: string;
};

function escapeHtml(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

export async function sendPasswordResetEmail(
  input: SendPasswordResetEmailInput
): Promise<void> {
  const name = input.displayName?.trim();
  const greetingName = name && name.length > 0 ? name : "there";

  const subject = "Reset your PoolBright password";
  const text = [
    `Hi ${greetingName},`,
    "",
    "We received a request to reset your PoolBright password.",
    `Reset your password using this link: ${input.resetUrl}`,
    "",
    "If you did not request this, you can safely ignore this email.",
  ].join("\n");

  const html = [
    `<p>Hi ${escapeHtml(greetingName)},</p>`,
    "<p>We received a request to reset your PoolBright password.</p>",
    `<p><a href="${escapeHtml(input.resetUrl)}">Reset your password</a></p>`,
    "<p>If you did not request this, you can safely ignore this email.</p>",
  ].join("");

  const response = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${input.resendApiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      from: input.fromEmail,
      to: [input.toEmail],
      subject,
      text,
      html,
    }),
  });

  if (!response.ok) {
    const errorText = await response.text();
    throw new Error(`Resend request failed (${response.status}): ${errorText}`);
  }
}
