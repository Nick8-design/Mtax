const { Resend } = require('resend');

async function sendSubmissionReceipt(record) {
  if (!process.env.RESEND_API_KEY || !record.email) return { skipped: true };

  const resend = new Resend(process.env.RESEND_API_KEY);
  const from = process.env.RESEND_FROM_EMAIL;
  if (!from) {
    console.warn('RESEND_FROM_EMAIL is unset; skipping PAYE submission receipt');
    return { skipped: true };
  }

  return resend.emails.send({
    from,
    to: record.email,
    subject: `PAYE return submitted for ${record.tax_month}`,
    text: `Hello ${record.full_name}, your PAYE return for ${record.tax_month} has been submitted. PAYE due: KES ${record.paye_due}.`,
    html: `<p>Hello ${escapeHtml(record.full_name)},</p><p>Your PAYE return for <strong>${escapeHtml(record.tax_month)}</strong> has been submitted.</p><p>PAYE due: KES ${escapeHtml(record.paye_due)}.</p>`,
  });
}

async function sendWelcomeEmail(user) {
  if (!process.env.RESEND_API_KEY || !user.email || !process.env.RESEND_FROM_EMAIL) {
    return { skipped: true };
  }
  const resend = new Resend(process.env.RESEND_API_KEY);
  return resend.emails.send({
    from: process.env.RESEND_FROM_EMAIL,
    to: user.email,
    subject: 'Welcome to Etaxfiler PAYE Return Helper',
    text: `Hello ${user.full_name}, your PAYE Return Helper account is ready.`,
    html: `<p>Hello ${escapeHtml(user.full_name)}, your PAYE Return Helper account is ready.</p>`,
  });
}

function escapeHtml(value) {
  return String(value).replace(/[&<>"']/g, (character) => ({
    '&': '&amp;',
    '<': '&lt;',
    '>': '&gt;',
    '"': '&quot;',
    "'": '&#39;',
  })[character]);
}

module.exports = { sendSubmissionReceipt, sendWelcomeEmail };