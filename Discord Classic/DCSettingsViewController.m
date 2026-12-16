//
//  DCSettingsViewController.m
//  Discord Classic
//

#import "DCSettingsViewController.h"
#import "DCServerCommunicator.h"
#import "DCInfoPageViewController.h"

@interface DCSettingsViewController ()
@property (nonatomic) BOOL tokenWasPersisted;
@end

@implementation DCSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.title = @"Configuração";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Salvar"
                                                                               style:UIBarButtonItemStyleDone
                                                                              target:self
                                                                              action:@selector(saveAndReturn)];
    self.tableView.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    self.tableView.separatorColor = [UIColor colorWithWhite:0.22 alpha:1.0];
    self.tableView.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    self.tableView.rowHeight = 88.0;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;

    UITextField *field = [[UITextField alloc] initWithFrame:CGRectZero];
    field.secureTextEntry = YES;
    field.textColor = [UIColor colorWithWhite:0.96 alpha:1.0];
    field.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
    field.backgroundColor = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
    field.keyboardAppearance = UIKeyboardAppearanceDark;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.spellCheckingType = UITextSpellCheckingTypeNo;
    field.clearButtonMode = UITextFieldViewModeWhileEditing;
    field.placeholder = @"Token da conta";
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.returnKeyType = UIReturnKeyDone;
    field.secureTextEntry = YES;
    self.tokenInputField = field;

    NSString *savedToken = DCServerCommunicator.sharedInstance.token;
    if (savedToken.length > 0)
        self.tokenInputField.text = savedToken;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.tokenWasPersisted = NO;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (!self.tokenWasPersisted)
        [self persistToken];
}

- (BOOL)persistToken {
    NSString *updatedToken = self.tokenInputField.text ?: @"";
    if (![DCServerCommunicator saveUserToken:updatedToken]) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Falha ao salvar"
                                                        message:@"Não foi possível salvar o token no Chaveiro deste dispositivo."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return NO;
    }

    [NSUserDefaults.standardUserDefaults removeObjectForKey:@"token"];
    NSString *oldToken = DCServerCommunicator.sharedInstance.token ?: @"";
    if (![oldToken isEqualToString:updatedToken]) {
        DCServerCommunicator.sharedInstance.token = updatedToken.length > 0 ? updatedToken : nil;
        [DCServerCommunicator.sharedInstance reconnect];
    }
    self.tokenWasPersisted = YES;
    return YES;
}

- (void)saveAndReturn {
    [self.tokenInputField resignFirstResponder];
    if ([self persistToken] && self.navigationController.viewControllers.count > 1)
        [self.navigationController popViewControllerAnimated:YES];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"CONEXÃO" : @"APLICATIVO";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0)
        return @"O token é uma credencial de acesso. Ele fica salvo no Chaveiro deste dispositivo e não é exibido em texto.";
    return @"Cliente comunitário, sem chamadas de voz. Compatibilidade pretendida: iOS 9 e ARMv7.";
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    return section == 0 ? 62.0 : 52.0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *tokenIdentifier = @"TokenEntryCell";
    static NSString *aboutIdentifier = @"AboutCell";
    if (indexPath.section == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:tokenIdentifier];
        if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:tokenIdentifier];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.backgroundColor = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
        cell.contentView.backgroundColor = cell.backgroundColor;
        UILabel *label = (UILabel *)[cell.contentView viewWithTag:9020];
        if (!label) {
            label = [[UILabel alloc] initWithFrame:CGRectZero];
            label.tag = 9020;
            label.text = @"Token de acesso";
            label.textColor = [UIColor colorWithWhite:0.74 alpha:1.0];
            label.font = [UIFont systemFontOfSize:12.0];
            [cell.contentView addSubview:label];
        }
        label.frame = CGRectMake(15.0, 8.0, cell.contentView.bounds.size.width - 30.0, 18.0);
        self.tokenInputField.frame = CGRectMake(15.0, 31.0, cell.contentView.bounds.size.width - 30.0, 43.0);
        if (self.tokenInputField.superview != cell.contentView) {
            [self.tokenInputField removeFromSuperview];
            [cell.contentView addSubview:self.tokenInputField];
        }
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:aboutIdentifier];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:aboutIdentifier];
    cell.textLabel.text = @"Sobre e compatibilidade";
    cell.detailTextLabel.text = @"Discord Classic 1.4 · iOS 9 · ARMv7";
    cell.textLabel.textColor = [UIColor colorWithWhite:0.94 alpha:1.0];
    cell.detailTextLabel.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
    cell.backgroundColor = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
    cell.contentView.backgroundColor = cell.backgroundColor;
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    (void)section;
    if ([view isKindOfClass:UITableViewHeaderFooterView.class])
        ((UITableViewHeaderFooterView *)view).textLabel.textColor = [UIColor colorWithWhite:0.70 alpha:1.0];
}

- (void)tableView:(UITableView *)tableView willDisplayFooterView:(UIView *)view forSection:(NSInteger)section {
    (void)section;
    if ([view isKindOfClass:UITableViewHeaderFooterView.class])
        ((UITableViewHeaderFooterView *)view).textLabel.textColor = [UIColor colorWithWhite:0.62 alpha:1.0];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1) {
        DCInfoPageViewController *about = [[DCInfoPageViewController alloc] initWithStyle:UITableViewStyleGrouped];
        [self.navigationController pushViewController:about animated:YES];
    }
}

- (IBAction)openTutorial:(id)sender {
    (void)sender;
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Proteja seu token"
                                                    message:@"Este cliente é comunitário e não oficial. O token é uma credencial: não o envie por e-mail ou SMS nem o compartilhe."
                                                   delegate:nil
                                          cancelButtonTitle:@"Entendi"
                                          otherButtonTitles:nil];
    [alert show];
}

@end
