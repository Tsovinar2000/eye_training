import 'package:flutter/material.dart';

String tr(BuildContext context, String text) =>
    translate(Localizations.localeOf(context).languageCode, text);
String translate(String language, String text) {
  if (language != 'en') {
    final hy = language == 'hy';
    final hello = RegExp(r'^Hello, (.*)\.$').firstMatch(text);
    if (hello != null) {
      return hy ? 'Բարև, ${hello[1]}։' : 'Здравствуйте, ${hello[1]}.';
    }
    final step = RegExp(r'^(\d+) of 3$').firstMatch(text);
    if (step != null) return hy ? '${step[1]} / 3' : '${step[1]} из 3';
    final seconds = RegExp(r'^(\d+) seconds$').firstMatch(text);
    if (seconds != null) {
      return hy ? '${seconds[1]} վայրկյան' : '${seconds[1]} сек.';
    }
    final hours = RegExp(
      r'^Typical screen time: (\d+) hours/day$',
    ).firstMatch(text);
    if (hours != null) {
      return hy
          ? 'Էկրանի ժամանակ՝ ${hours[1]} ժամ/օր'
          : 'Время у экрана: ${hours[1]} ч/день';
    }
    final interval = RegExp(
      r'^Preferred break interval: (\d+) minutes$',
    ).firstMatch(text);
    if (interval != null) {
      return hy
          ? 'Ընդմիջման միջակայք՝ ${interval[1]} րոպե'
          : 'Интервал перерывов: ${interval[1]} мин.';
    }
    final rhythm = RegExp(
      r'^Your preferred rhythm: a break every (\d+) minutes\.',
    ).firstMatch(text);
    if (rhythm != null) {
      return hy
          ? 'Ընդմիջում յուրաքանչյուր ${rhythm[1]} րոպեն մեկ։ Եթե հարմար է, 20 վայրկյան նայեք հեռավոր առարկային։'
          : 'Перерыв каждые ${rhythm[1]} мин. Если комфортно, 20 секунд посмотрите на дальний объект.';
    }
  }
  final pair = translations[text];
  return pair == null
      ? text
      : pair[language == 'hy'
            ? 0
            : language == 'ru'
            ? 1
            : 2];
}

class LText extends StatelessWidget {
  const LText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  @override
  Widget build(BuildContext context) => Text(
    tr(context, data),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}

// Each entry is Armenian, Russian, English. User-entered content is never translated.
const translations = <String, List<String>>{
  'Daily care': ['Ամենօրյա խնամք', 'Ежедневный уход', 'Daily care'],
  'Daily check-in': [
    'Ամենօրյա գրանցում',
    'Ежедневная запись',
    'Daily check-in',
  ],
  'Progress': ['Առաջընթաց', 'Динамика', 'Progress'],
  'Doctor report': [
    'Հաշվետվություն բժշկի համար',
    'Отчёт для врача',
    'Doctor report',
  ],
  'Routine preferences': [
    'Ռեժիմի նախընտրանքներ',
    'Настройки распорядка',
    'Routine preferences',
  ],
  'Distance viewing': ['Հայացք դեպի հեռու', 'Взгляд вдаль', 'Distance viewing'],
  'Gentle blinking': ['Մեղմ թարթում', 'Мягкое моргание', 'Gentle blinking'],
  'Optional relaxation': [
    'Ընտրովի հանգիստ',
    'Необязательный отдых',
    'Optional relaxation',
  ],
  'Symptom check-in': [
    'Ախտանիշների գրանցում',
    'Запись симптомов',
    'Symptom check-in',
  ],
  'Your medication instructions': [
    'Ձեր դեղորայքի ցուցումները',
    'Ваши указания по лекарствам',
    'Your medication instructions',
  ],
  'Dryness': ['Չորություն', 'Сухость', 'Dryness'],
  'Blurry distance vision': [
    'Հեռուն տեսնելու մշուշոտություն',
    'Нечёткость зрения вдаль',
    'Blurry distance vision',
  ],
  'Eye fatigue': ['Աչքերի հոգնածություն', 'Усталость глаз', 'Eye fatigue'],
  'Headache': ['Գլխացավ', 'Головная боль', 'Headache'],
  'Left eye': ['Ձախ աչք', 'Левый глаз', 'Left eye'],
  'Right eye': ['Աջ աչք', 'Правый глаз', 'Right eye'],
  'Both eyes': ['Երկու աչք', 'Оба глаза', 'Both eyes'],
  'Estimated screen hours': [
    'Էկրանի մոտ մոտավոր ժամեր',
    'Примерное время у экрана',
    'Estimated screen hours',
  ],
  'Notes (optional)': [
    'Նշումներ (ընտրովի)',
    'Заметки (необязательно)',
    'Notes (optional)',
  ],
  'Save': ['Պահպանել', 'Сохранить', 'Save'],
  'Cancel': ['Չեղարկել', 'Отмена', 'Cancel'],
  'Delete': ['Ջնջել', 'Удалить', 'Delete'],
  'Edit': ['Խմբագրել', 'Изменить', 'Edit'],
  'History': ['Պատմություն', 'История', 'History'],
  'No check-ins yet. Missing days are not treated as zero symptoms.': [
    'Գրանցումներ դեռ չկան։ Բաց թողնված օրերը զրոյական չեն համարվում։',
    'Записей пока нет. Пропущенные дни не считаются нулевыми симптомами.',
    'No check-ins yet. Missing days are not treated as zero symptoms.',
  ],
  'Self-reported symptoms, not a diagnosis.': [
    'Ինքնուրույն հաղորդված ախտանիշներ, ոչ ախտորոշում։',
    'Симптомы со слов пользователя, не диагноз.',
    'Self-reported symptoms, not a diagnosis.',
  ],
  'Allow local health tracking': [
    'Թույլատրել առողջության տեղային գրանցումը',
    'Разрешить локальный дневник здоровья',
    'Allow local health tracking',
  ],
  'Your symptom records, notes and medication instructions stay in secure storage on this device. Nothing is sent to AI or a server. You can withdraw consent and erase this health history.': [
    'Ախտանիշները, նշումներն ու դեղորայքի ցուցումները պահվում են այս սարքի անվտանգ պահոցում։ Դրանք չեն ուղարկվում ԱԲ-ին կամ սերվերին։ Կարող եք հետ վերցնել համաձայնությունը և ջնջել այս պատմությունը։',
    'Симптомы, заметки и указания по лекарствам хранятся в защищённом хранилище устройства. Данные не отправляются ИИ или на сервер. Можно отозвать согласие и удалить историю.',
    'Your symptom records, notes and medication instructions stay in secure storage on this device. Nothing is sent to AI or a server. You can withdraw consent and erase this health history.',
  ],
  'I agree to local health tracking': [
    'Համաձայն եմ տեղային գրանցմանը',
    'Согласен на локальный дневник',
    'I agree to local health tracking',
  ],
  'Withdraw tracking consent and erase health history': [
    'Հետ վերցնել համաձայնությունը և ջնջել առողջության պատմությունը',
    'Отозвать согласие и удалить историю здоровья',
    'Withdraw tracking consent and erase health history',
  ],
  'Delete this check-in?': [
    'Ջնջե՞լ այս գրանցումը։',
    'Удалить эту запись?',
    'Delete this check-in?',
  ],
  'This action cannot be undone.': [
    'Այս գործողությունն անվերադարձ է։',
    'Это действие нельзя отменить.',
    'This action cannot be undone.',
  ],
  'Retry': ['Կրկին փորձել', 'Повторить', 'Retry'],
  'storageError': [
    'Չհաջողվեց բացել տվյալները։ Կրկին փորձեք։',
    'Не удалось открыть данные. Повторите попытку.',
    'Could not open your care data. Please retry.',
  ],
  'saveError': [
    'Չհաջողվեց պահպանել։ Նախորդ տվյալները պահպանված են։ Կրկին փորձեք։',
    'Не удалось сохранить. Прежние данные сохранены. Повторите попытку.',
    'Could not save. Your previous data is preserved. Please retry.',
  ],
  'reminderError': [
    'Հիշեցումները չթարմացվեցին։ Կրկին փորձեք։',
    'Не удалось обновить напоминания. Повторите попытку.',
    'Reminders could not be refreshed. Please retry.',
  ],
  'Work start': ['Աշխատանքի սկիզբ', 'Начало работы', 'Work start'],
  'Work end': ['Աշխատանքի ավարտ', 'Конец работы', 'Work end'],
  'Quiet hours start': [
    'Լուռ ժամերի սկիզբ',
    'Начало тихих часов',
    'Quiet hours start',
  ],
  'Quiet hours end': [
    'Լուռ ժամերի ավարտ',
    'Конец тихих часов',
    'Quiet hours end',
  ],
  'Break interval (minutes)': [
    'Ընդմիջումների միջակայք (րոպե)',
    'Интервал перерывов (минуты)',
    'Break interval (minutes)',
  ],
  'Workdays': ['Աշխատանքային օրեր', 'Рабочие дни', 'Workdays'],
  'Enable notifications': [
    'Միացնել ծանուցումները',
    'Включить уведомления',
    'Enable notifications',
  ],
  'Pause reminders': [
    'Դադարեցնել հիշեցումները',
    'Приостановить напоминания',
    'Pause reminders',
  ],
  'Clinician or user-provided medication instructions': [
    'Բժշկի կամ օգտատիրոջ մուտքագրած դեղորայքի ցուցումներ',
    'Указания по лекарствам от врача или пользователя',
    'Clinician or user-provided medication instructions',
  ],
  'Add explicit medication reminder time': [
    'Ավելացնել դեղորայքի հիշեցման հստակ ժամ',
    'Добавить явно заданное время приёма',
    'Add explicit medication reminder time',
  ],
  'No dosing or medication changes are suggested. Quiet hours also apply to medication reminders.': [
    'Դեղաչափեր կամ դեղորայքի փոփոխություններ չեն առաջարկվում։ Լուռ ժամերը գործում են նաև դեղորայքի հիշեցումների համար։',
    'Дозировки и изменения лечения не предлагаются. Тихие часы действуют и для лекарственных напоминаний.',
    'No dosing or medication changes are suggested. Quiet hours also apply to medication reminders.',
  ],
  'Work start and end must differ. Medication times require your explicit instructions.': [
    'Աշխատանքի սկիզբն ու ավարտը պետք է տարբեր լինեն։ Դեղորայքի ժամերը պահանջում են ձեր հստակ ցուցումները։',
    'Начало и конец работы должны различаться. Для времени приёма нужны ваши явные указания.',
    'Work start and end must differ. Medication times require your explicit instructions.',
  ],
  'Equal quiet-hour times disable quiet hours. Screen hours limit the break window within your workday.': [
    'Նույն լուռ ժամերը անջատում են լուռ ռեժիմը։ Էկրանի ժամերը սահմանափակում են ընդմիջումները աշխատանքային օրվա ընթացքում։',
    'Одинаковое начало и конец отключают тихие часы. Время у экрана ограничивает окно перерывов внутри рабочего дня.',
    'Equal quiet-hour times disable quiet hours. Screen hours limit the break window within your workday.',
  ],
  'Permission granted': [
    'Թույլտվությունը տրված է',
    'Разрешение получено',
    'Permission granted',
  ],
  'Permission not granted. Enable notifications in system settings if previously denied.': [
    'Թույլտվություն չկա։ Եթե մերժել եք, միացրեք ծանուցումները համակարգի կարգավորումներում։',
    'Разрешение не получено. После отказа включите уведомления в настройках системы.',
    'Permission not granted. Enable notifications in system settings if previously denied.',
  ],
  'Offline reminders are queued up to the next 60 tasks. Open the app regularly to refill. Android may delay delivery; system settings can suppress alerts.': [
    'Անցանց հերթում պահվում են հաջորդ 60 հիշեցումները։ Պարբերաբար բացեք ծրագիրը՝ լրացնելու համար։ Android-ը կարող է ուշացնել, իսկ համակարգը՝ լռեցնել ծանուցումները։',
    'В офлайн-очереди до 60 ближайших задач. Регулярно открывайте приложение для пополнения. Android может задерживать, а система — отключать уведомления.',
    'Offline reminders are queued up to the next 60 tasks. Open the app regularly to refill. Android may delay delivery; system settings can suppress alerts.',
  ],
  'Done': ['Ավարտված', 'Готово', 'Done'],
  'Taken (self-reported)': [
    'Ընդունված (ինքնուրույն գրանցված)',
    'Принято (со слов пользователя)',
    'Taken (self-reported)',
  ],
  'Skipped (self-reported)': [
    'Բաց թողնված (ինքնուրույն գրանցված)',
    'Пропущено (со слов пользователя)',
    'Skipped (self-reported)',
  ],
  'Snooze 10 minutes': [
    'Հետաձգել 10 րոպե',
    'Отложить на 10 минут',
    'Snooze 10 minutes',
  ],
  'No tasks today. Adjust your workdays, screen time or quiet hours.': [
    'Այսօր առաջադրանքներ չկան։ Փոխեք աշխատանքային օրերը, էկրանի ժամանակը կամ լուռ ժամերը։',
    'Сегодня задач нет. Измените рабочие дни, время у экрана или тихие часы.',
    'No tasks today. Adjust your workdays, screen time or quiet hours.',
  ],
  'General wellness suggestions. The schedule does not treat or cure pseudomyopia.': [
    'Ընդհանուր առողջարար առաջարկներ։ Այս ռեժիմը չի բուժում կեղծ կարճատեսությունը։',
    'Общие рекомендации для комфорта. Распорядок не лечит псевдомиопию.',
    'General wellness suggestions. The schedule does not treat or cure pseudomyopia.',
  ],
  'Week': ['Շաբաթ', 'Неделя', 'Week'],
  'Month': ['Ամիս', 'Месяц', 'Month'],
  'Completed breaks': [
    'Ավարտված ընդմիջումներ',
    'Завершённые перерывы',
    'Completed breaks',
  ],
  'Routine adherence': [
    'Ռեժիմի պահպանում',
    'Выполнение распорядка',
    'Routine adherence',
  ],
  'No due tasks recorded': [
    'Ժամանակը հասած գրանցված առաջադրանքներ չկան',
    'Нет задач с наступившим сроком',
    'No due tasks recorded',
  ],
  'Only tasks recorded by the app are counted. Missing days stay blank. Observed changes do not prove a cure or causation.': [
    'Հաշվվում են միայն ծրագրում գրանցված առաջադրանքները։ Բաց թողնված օրերը մնում են դատարկ։ Փոփոխությունները չեն ապացուցում բուժում կամ պատճառահետևանքային կապ։',
    'Учитываются только задачи, записанные приложением. Пропуски остаются пустыми. Изменения не доказывают излечение или причинную связь.',
    'Only tasks recorded by the app are counted. Missing days stay blank. Observed changes do not prove a cure or causation.',
  ],
  'Select reporting period': [
    'Ընտրել ժամանակահատվածը',
    'Выбрать период',
    'Select reporting period',
  ],
  'Notes for the ophthalmologist': [
    'Նշումներ ակնաբույժի համար',
    'Заметки для офтальмолога',
    'Notes for the ophthalmologist',
  ],
  'Preview / print / share PDF': [
    'Դիտել / տպել / կիսվել PDF-ով',
    'Просмотр / печать / отправка PDF',
    'Preview / print / share PDF',
  ],
  'Export creates a separate sensitive document. Choose carefully where you share or save it.': [
    'Արտահանումը ստեղծում է զգայուն տվյալներով առանձին փաստաթուղթ։ Զգուշորեն ընտրեք՝ որտեղ պահել կամ կիսվել։',
    'Экспорт создаёт отдельный документ с чувствительными данными. Выбирайте место сохранения и получателя внимательно.',
    'Export creates a separate sensitive document. Choose carefully where you share or save it.',
  ],
  'Could not generate report. Please retry.': [
    'Չհաջողվեց ստեղծել հաշվետվությունը։ Կրկին փորձեք։',
    'Не удалось создать отчёт. Повторите попытку.',
    'Could not generate report. Please retry.',
  ],
  'Self-reported eye wellness summary': [
    'Աչքերի ինքնագնահատված վիճակի ամփոփում',
    'Сводка самонаблюдения за состоянием глаз',
    'Self-reported eye wellness summary',
  ],
  'No medication adherence recorded.': [
    'Դեղորայքի ընդունման գրանցումներ չկան։',
    'Нет записей о приёме лекарств.',
    'No medication adherence recorded.',
  ],
  'Medication adherence (self-reported)': [
    'Դեղորայքի ընդունում (ինքնագնահատում)',
    'Приём лекарств (со слов пользователя)',
    'Medication adherence (self-reported)',
  ],
  'Recorded days': ['Գրանցված օրեր', 'Дней с записями', 'Recorded days'],
  'No data': ['Տվյալներ չկան', 'Нет данных', 'No data'],
  'Language': ['Լեզու', 'Язык', 'Language'],
  'Your care history is stored locally.': [
    'Խնամքի պատմությունը պահվում է սարքում։',
    'История ухода хранится на устройстве.',
    'Your care history is stored locally.',
  ],
  "Settings": ["Կարգավորումներ", "Настройки", "Settings"],
  "Settings & privacy": [
    "Կարգավորումներ և գաղտնիություն",
    "Настройки и конфиденциальность",
    "Settings & privacy",
  ],
  "Make it yours": ["Հարմարեցրեք ձեզ", "Настройте под себя", "Make it yours"],
  "Appearance": ["Արտաքին տեսք", "Оформление", "Appearance"],
  "Follow device": ["Ըստ սարքի", "Как на устройстве", "Follow device"],
  "Light": ["Բաց", "Светлая", "Light"],
  "Dark": ["Մուգ", "Тёмная", "Dark"],
  "Store optional health answers": [
    "Պահպանել ընտրովի առողջական պատասխանները",
    "Хранить необязательные ответы о здоровье",
    "Store optional health answers",
  ],
  "Turning this off deletes the saved health answers.": [
    "Անջատելը ջնջում է պահպանված առողջական պատասխանները։",
    "Отключение удаляет сохранённые ответы о здоровье.",
    "Turning this off deletes the saved health answers.",
  ],
  "Your data stays on this device in platform secure storage. There is no cloud sync, analytics tracking, or AI transmission in this version. Data is retained until you delete it. Device backup behavior depends on your platform settings.": [
    "Տվյալները մնում են սարքի անվտանգ պահոցում։ Այս տարբերակում չկան ամպային համաժամեցում, վերլուծական հետևում կամ ԱԲ փոխանցում։ Տվյալները պահվում են մինչև ջնջելը։ Պահուստավորումը կախված է սարքի կարգավորումներից։",
    "Данные остаются в защищённом хранилище устройства. В этой версии нет облачной синхронизации, телеметрии и передачи ИИ. Данные хранятся до удаления. Резервное копирование зависит от настроек устройства.",
    "Your data stays on this device in platform secure storage. There is no cloud sync, analytics tracking, or AI transmission in this version. Data is retained until you delete it. Device backup behavior depends on your platform settings.",
  ],
  "Medical information": [
    "Բժշկական տեղեկություն",
    "Медицинская информация",
    "Medical information",
  ],
  "Delete all app data": [
    "Ջնջել ծրագրի բոլոր տվյալները",
    "Удалить все данные приложения",
    "Delete all app data",
  ],
  "Delete your data?": [
    "Ջնջե՞լ ձեր տվյալները։",
    "Удалить ваши данные?",
    "Delete your data?",
  ],
  "Your profile, care history, preferences and session count will be permanently removed and notifications canceled. You will return to onboarding.": [
    "Ձեր պրոֆիլը, խնամքի պատմությունը, նախընտրանքներն ու սեանսների քանակը կջնջվեն, իսկ ծանուցումները՝ կչեղարկվեն։ Կվերադառնաք սկզբնական կարգավորմանը։",
    "Профиль, история ухода, настройки и счётчик сеансов будут удалены, уведомления отменены. Вы вернётесь к первоначальной настройке.",
    "Your profile, care history, preferences and session count will be permanently removed and notifications canceled. You will return to onboarding.",
  ],
  "These activities support comfort and healthy screen habits. They do not treat pseudomyopia, reverse myopia, or restore vision.": [
    "Այս գործողություններն աջակցում են հարմարավետությանն ու էկրանի օգտագործման առողջ սովորություններին։ Դրանք չեն բուժում կեղծ կարճատեսությունը, չեն վերացնում կարճատեսությունը կամ վերականգնում տեսողությունը։",
    "Эти занятия поддерживают комфорт и здоровые привычки работы с экраном. Они не лечат псевдомиопию, не устраняют близорукость и не восстанавливают зрение.",
    "These activities support comfort and healthy screen habits. They do not treat pseudomyopia, reverse myopia, or restore vision.",
  ],
  "Sudden vision loss, severe eye pain, new flashes, or a curtain over your vision need urgent professional care. Seek emergency eye care now rather than using this app.": [
    "Տեսողության հանկարծակի կորուստը, աչքի ուժեղ ցավը, նոր փայլատակումները կամ տեսադաշտի վարագույրը պահանջում են շտապ մասնագիտական օգնություն։ Անմիջապես դիմեք շտապ ակնաբուժական օգնության։",
    "Внезапная потеря зрения, сильная боль в глазу, новые вспышки или пелена требуют срочной профессиональной помощи. Немедленно обратитесь за неотложной офтальмологической помощью.",
    "Sudden vision loss, severe eye pain, new flashes, or a curtain over your vision need urgent professional care. Seek emergency eye care now rather than using this app.",
  ],
  "A little care.\nA calmer day.": [
    "Մի փոքր խնամք։\nԱվելի հանգիստ օր։",
    "Немного заботы.\nБолее спокойный день.",
    "A little care.\nA calmer day.",
  ],
  "Your privacy comes first.": [
    "Ձեր գաղտնիությունն առաջնային է։",
    "Ваша конфиденциальность прежде всего.",
    "Your privacy comes first.",
  ],
  "Make space for a break.": [
    "Ժամանակ հատկացրեք ընդմիջմանը։",
    "Найдите время для перерыва.",
    "Make space for a break.",
  ],
  "Build a gentle routine for screen-heavy days. Start small, pause often, and notice how you feel.": [
    "Ստեղծեք մեղմ ռեժիմ էկրանի մոտ երկար օրերի համար։ Սկսեք փոքր քայլերից, հաճախ ընդմիջեք և նկատեք ձեր զգացողությունները։",
    "Создайте мягкий распорядок для дней у экрана. Начните с малого, чаще отдыхайте и замечайте своё самочувствие.",
    "Build a gentle routine for screen-heavy days. Start small, pause often, and notice how you feel.",
  ],
  "What should we call you? (optional)": [
    "Ինչպե՞ս դիմենք ձեզ (ընտրովի)",
    "Как к вам обращаться? (необязательно)",
    "What should we call you? (optional)",
  ],
  "Optional health answers are stored on this device using secure platform storage. Nothing is sent to a server or AI provider. You can delete your data in Settings.": [
    "Ընտրովի առողջական պատասխանները պահվում են այս սարքի անվտանգ պահոցում։ Ոչինչ չի ուղարկվում սերվերին կամ ԱԲ մատակարարին։ Կարող եք ջնջել տվյալները կարգավորումներում։",
    "Необязательные ответы о здоровье хранятся в защищённом хранилище устройства. Ничего не отправляется на сервер или провайдеру ИИ. Данные можно удалить в настройках.",
    "Optional health answers are stored on this device using secure platform storage. Nothing is sent to a server or AI provider. You can delete your data in Settings.",
  ],
  "Allow optional health answers": [
    "Թույլատրել ընտրովի առողջական պատասխանները",
    "Разрешить необязательные ответы о здоровье",
    "Allow optional health answers",
  ],
  "You can continue without sharing health information.": [
    "Կարող եք շարունակել առանց առողջական տեղեկության։",
    "Можно продолжить без предоставления сведений о здоровье.",
    "You can continue without sharing health information.",
  ],
  "Main concern": ["Հիմնական մտահոգություն", "Основная жалоба", "Main concern"],
  "Dry eyes": ["Աչքերի չորություն", "Сухость глаз", "Dry eyes"],
  "Diagnosed pseudomyopia": [
    "Ախտորոշված կեղծ կարճատեսություն",
    "Диагностированная псевдомиопия",
    "Diagnosed pseudomyopia",
  ],
  "General wellness": [
    "Ընդհանուր առողջություն",
    "Общее благополучие",
    "General wellness",
  ],
  "Previous laser eye surgery?": [
    "Նախկին լազերային աչքի վիրահատությո՞ւն",
    "Была ли лазерная операция на глазах?",
    "Previous laser eye surgery?",
  ],
  "Do you experience blurry vision?": [
    "Ունե՞ք մշուշոտ տեսողություն",
    "Бывает ли нечёткое зрение?",
    "Do you experience blurry vision?",
  ],
  "Diagnosis from an eye specialist?": [
    "Ունե՞ք ակնաբույժի ախտորոշում",
    "Есть ли диагноз офтальмолога?",
    "Diagnosis from an eye specialist?",
  ],
  "All questions are optional. Answers are not used to diagnose a condition.": [
    "Բոլոր հարցերն ընտրովի են։ Պատասխանները չեն օգտագործվում ախտորոշման համար։",
    "Все вопросы необязательны. Ответы не используются для постановки диагноза.",
    "All questions are optional. Answers are not used to diagnose a condition.",
  ],
  "Your schedule is saved as a preference. Enable optional reminders in Daily care. You can start a guided break from Home.": [
    "Ձեր ռեժիմը պահպանվում է որպես նախընտրանք։ Միացրեք ընտրովի հիշեցումները «Ամենօրյա խնամք» բաժնում։ Գլխավոր էջից կարող եք սկսել ուղղորդված ընդմիջում։",
    "Ваш распорядок сохраняется как предпочтение. Включите напоминания в разделе «Ежедневный уход». На главном экране можно начать перерыв.",
    "Your schedule is saved as a preference. Enable optional reminders in Daily care. You can start a guided break from Home.",
  ],
  "Begin my routine": [
    "Սկսել իմ ռեժիմը",
    "Начать мой распорядок",
    "Begin my routine",
  ],
  "Continue": ["Շարունակել", "Продолжить", "Continue"],
  "Back": ["Հետ", "Назад", "Back"],
  "Yes": ["Այո", "Да", "Yes"],
  "No": ["Ոչ", "Нет", "No"],
  "Prefer not to answer": [
    "Նախընտրում եմ չպատասխանել",
    "Предпочитаю не отвечать",
    "Prefer not to answer",
  ],
  "Saving…": ["Պահպանում…", "Сохранение…", "Saving…"],
  "YOUR DAILY MOMENT OF CARE": [
    "ՁԵՐ ԱՄԵՆՕՐՅԱ ԽՆԱՄՔԻ ՊԱՀԸ",
    "ВАШ ЕЖЕДНЕВНЫЙ МОМЕНТ ЗАБОТЫ",
    "YOUR DAILY MOMENT OF CARE",
  ],
  "Welcome to a calmer day.": [
    "Բարի գալուստ ավելի հանգիստ օր։",
    "Начните более спокойный день.",
    "Welcome to a calmer day.",
  ],
  "Small pauses. More comfortable screen habits.": [
    "Փոքր ընդմիջումներ։ Էկրանի ավելի հարմարավետ օգտագործում։",
    "Небольшие паузы. Более комфортная работа с экраном.",
    "Small pauses. More comfortable screen habits.",
  ],
  "Let your eyes take a breath.": [
    "Թող ձեր աչքերը հանգստանան։",
    "Дайте глазам отдохнуть.",
    "Let your eyes take a breath.",
  ],
  "Start a gentle break": [
    "Սկսել մեղմ ընդմիջում",
    "Начать мягкий перерыв",
    "Start a gentle break",
  ],
  "Your wellness routine": [
    "Ձեր առողջարար ռեժիմը",
    "Ваш распорядок для комфорта",
    "Your wellness routine",
  ],
  "Comfort sessions completed": [
    "Ավարտված հանգստի սեանսներ",
    "Завершённые сеансы отдыха",
    "Comfort sessions completed",
  ],
  "All time, on this device": [
    "Ամբողջ ընթացքում՝ այս սարքում",
    "За всё время на этом устройстве",
    "All time, on this device",
  ],
  "A gentle reminder": [
    "Մեղմ հիշեցում",
    "Мягкое напоминание",
    "A gentle reminder",
  ],
  "Blink naturally. Follow your own clinician’s care instructions.": [
    "Թարթեք բնականորեն։ Հետևեք ձեր բժշկի ցուցումներին։",
    "Моргайте естественно. Следуйте указаниям своего врача.",
    "Blink naturally. Follow your own clinician’s care instructions.",
  ],
  "When to seek urgent care": [
    "Երբ դիմել շտապ օգնության",
    "Когда нужна срочная помощь",
    "When to seek urgent care",
  ],
  "A little pause, well taken.": [
    "Փոքր ու օգտակար հանգիստ։",
    "Небольшая пауза завершена.",
    "A little pause, well taken.",
  ],
  "Look away. Let yourself rest.": [
    "Նայեք հեռուն։ Թույլ տվեք ձեզ հանգստանալ։",
    "Отведите взгляд. Дайте себе отдохнуть.",
    "Look away. Let yourself rest.",
  ],
  "Look at a comfortable distant object, approximately 6 meters away. You do not need to watch this screen. A gentle cue will mark the end; sound and vibration depend on device settings.": [
    "Նայեք հարմար հեռավոր առարկայի՝ մոտ 6 մետր հեռավորությամբ։ Պետք չէ նայել այս էկրանին։ Մեղմ ազդանշանը կնշի ավարտը․ ձայնն ու թրթռումը կախված են սարքի կարգավորումներից։",
    "Посмотрите на удобный дальний объект примерно в 6 метрах. Не нужно смотреть на экран. Мягкий сигнал отметит конец; звук и вибрация зависят от настроек устройства.",
    "Look at a comfortable distant object, approximately 6 meters away. You do not need to watch this screen. A gentle cue will mark the end; sound and vibration depend on device settings.",
  ],
  "Stop immediately": [
    "Անմիջապես դադարեցնել",
    "Немедленно остановить",
    "Stop immediately",
  ],
  "Start 20-second break": [
    "Սկսել 20 վայրկյան հանգիստ",
    "Начать перерыв на 20 секунд",
    "Start 20-second break",
  ],
  "Completion saved": [
    "Ավարտը պահպանված է",
    "Завершение сохранено",
    "Completion saved",
  ],
  "Record completed break": [
    "Գրանցել ավարտված ընդմիջումը",
    "Записать завершённый перерыв",
    "Record completed break",
  ],
  "Stop if you feel discomfort. Leaving the app cancels an active timer. This is a foreground comfort timer, not a background reminder.": [
    "Դադարեցրեք անհարմարության դեպքում։ Ծրագրից դուրս գալը չեղարկում է գործող ժամաչափը։ Սա բաց ծրագրի հանգստի ժամաչափ է, ոչ ֆոնային հիշեցում։",
    "Остановитесь при дискомфорте. Выход из приложения отменяет таймер. Это таймер отдыха в открытом приложении, а не фоновое напоминание.",
    "Stop if you feel discomfort. Leaving the app cancels an active timer. This is a foreground comfort timer, not a background reminder.",
  ],
  "Your saved data could not be opened. Please retry.": [
    "Չհաջողվեց բացել պահպանված տվյալները։ Կրկին փորձեք։",
    "Не удалось открыть сохранённые данные. Повторите попытку.",
    "Your saved data could not be opened. Please retry.",
  ],
  "Could not save your changes. Please try again.": [
    "Չհաջողվեց պահպանել փոփոխությունները։ Կրկին փորձեք։",
    "Не удалось сохранить изменения. Повторите попытку.",
    "Could not save your changes. Please try again.",
  ],
  "Could not delete your data. Please retry.": [
    "Չհաջողվեց ջնջել տվյալները։ Կրկին փորձեք։",
    "Не удалось удалить данные. Повторите попытку.",
    "Could not delete your data. Please retry.",
  ],
  'Workdays refer to shift start dates. An end earlier than the start means an overnight shift.': [
    'Աշխատանքային օրերը հերթափոխի սկզբի օրերն են։ Սկզբից վաղ ավարտը նշանակում է գիշերային հերթափոխ։',
    'Рабочие дни — даты начала смены. Окончание раньше начала означает ночную смену.',
    'Workdays refer to shift start dates. An end earlier than the start means an overnight shift.',
  ],
  'Recent dryness or fatigue of 6/10 or more uses a 20-minute comfort interval when your preference is longer. Blinking and relaxation remain optional. Follow your clinician’s activity instructions.': [
    'Վերջին չորության կամ հոգնածության 6/10 և ավելի գնահատման դեպքում ավելի երկար միջակայքը դառնում է 20 րոպե։ Թարթումն ու հանգիստը մնում են ընտրովի։ Հետևեք ձեր բժշկի ցուցումներին։',
    'При недавней сухости или усталости 6/10 и выше более длинный интервал сокращается до 20 минут для комфорта. Моргание и отдых остаются необязательными. Следуйте указаниям врача.',
    'Recent dryness or fatigue of 6/10 or more uses a 20-minute comfort interval when your preference is longer. Blinking and relaxation remain optional. Follow your clinician’s activity instructions.',
  ],
  'Scheduled reminders': [
    'Պլանավորված հիշեցումներ',
    'Запланировано напоминаний',
    'Scheduled reminders',
  ],
  'Scheduled through': [
    'Պլանավորված է մինչև',
    'Запланировано до',
    'Scheduled through',
  ],
};
