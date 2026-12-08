import { randomBytes } from 'node:crypto';
import { expect, test } from '@playwright/test';

const newAccount = () => ({
  login: `check_${randomBytes(6).toString('hex')}`,
  password: randomBytes(18).toString('base64url'),
});
const button = (page, name) => page.getByRole('button', { name, exact: true });
const nextFrame = page => page.evaluate(() => new Promise(resolve => {
  requestAnimationFrame(() => requestAnimationFrame(resolve));
}));

// Let Flutter activate the DOM editor after focus and process its input before
// moving the focus to the next control.
async function enter(page, label, value) {
  const field = page.getByLabel(label, { exact: true });
  await field.click();
  await nextFrame(page);
  await expect(field).toBeFocused();
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.insertText(value);
  await nextFrame(page);
  await expect.poll(() => field.evaluate(input => input.value.length)).toBe(value.length);
}

async function register(page, user) {
  await page.goto('/');
  await button(page, 'Создать аккаунт').click();
  await enter(page, 'Логин', user.login);
  await enter(page, 'Пароль', user.password);
  await button(page, 'Зарегистрироваться').click();
  await expect(page.getByText('Ваша история начинается здесь', { exact: true })).toBeVisible();
}

test('книга и статус переживают обновление, чужой аккаунт их не видит', async ({ page, browser, baseURL }) => {
  const owner = newAccount();
  const title = 'Солярис';
  await register(page, owner);
  await button(page, 'Добавить книгу').click();
  await button(page, 'На полку').click();
  await expect(page.getByText('Введите название книги', { exact: true }).first()).toBeVisible();
  await button(page, 'Отмена').click();
  await button(page, 'Добавить книгу').click();
  await enter(page, /^Название книги/, title);
  await enter(page, /^Автор/, 'Станислав Лем');
  await button(page, 'На полку').click();
  await button(page, 'Начать читать').click();
  await button(page, 'Отметить прочитанной').click();
  const finished = page.getByRole('checkbox', { name: 'Прочитано 1', exact: true });
  await expect(finished).toBeVisible();
  await finished.click();
  await expect(button(page, `Действия: ${title}`)).toBeVisible();
  await page.reload();
  await expect(finished).toBeVisible();
  await expect(button(page, `Действия: ${title}`)).toBeVisible();

  // Independent browser context, not a second tab sharing the first session.
  const other = await browser.newContext({ baseURL, viewport: { width: 390, height: 844 } });
  try {
    const stranger = await other.newPage();
    await register(stranger, newAccount());
    await expect(button(stranger, `Действия: ${title}`)).toHaveCount(0);
    await expect(button(stranger, 'Добавить первую книгу')).toBeVisible();
  } finally {
    await other.close();
  }

  await button(page, 'Выйти').click();
  await expect(button(page, 'Войти')).toBeVisible();
  await enter(page, 'Логин', owner.login);
  await enter(page, 'Пароль', 'wrong-credential');
  await button(page, 'Войти').click();
  await expect(page.getByText('Неверный логин или пароль.', { exact: true }).first()).toBeVisible();
  await enter(page, 'Пароль', owner.password);
  await button(page, 'Войти').click();
  await expect(button(page, `Действия: ${title}`)).toBeVisible();
  await expect(finished).toBeVisible();
});
