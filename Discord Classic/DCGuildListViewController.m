//
//  DCGuildListViewController.m
//  Discord Classic
//

#import "DCGuildListViewController.h"
#import "DCChannelListViewController.h"
#import "DCSettingsViewController.h"
#import "DCServerCommunicator.h"
#import "DCGuild.h"
#import "DCTools.h"

@implementation DCGuildListViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    UIColor *background = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    self.view.backgroundColor = background;
    self.tableView.backgroundColor = background;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    self.tableView.rowHeight = 58.0;
    [self.tableView registerClass:UITableViewCell.class forCellReuseIdentifier:@"Guild Cell"];

    self.navigationItem.title = @"Servidores";
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Convite"
                                                                              style:UIBarButtonItemStylePlain
                                                                             target:self
                                                                             action:@selector(joinGuildPrompt:)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Ajustes"
                                                                               style:UIBarButtonItemStylePlain
                                                                              target:self
                                                                              action:@selector(openSettings)];

    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleReady) name:@"READY" object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleReady) name:@"MESSAGE ACK" object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleReady) name:@"RELOAD GUILD LIST" object:nil];

    if (!DCServerCommunicator.sharedInstance.token.length) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.navigationController.topViewController == self)
                [self openSettings];
        });
    }
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)openSettings {
    if ([self.navigationController.topViewController isKindOfClass:DCSettingsViewController.class]) return;
    DCSettingsViewController *settings = [[DCSettingsViewController alloc] initWithStyle:UITableViewStyleGrouped];
    settings.navigationItem.title = @"Configuração";
    [self.navigationController pushViewController:settings animated:YES];
}

- (void)handleReady {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSArray *guilds = DCServerCommunicator.sharedInstance.guilds;
        if ([guilds isKindOfClass:NSArray.class]) {
            NSArray *sortedGuilds = [guilds sortedArrayUsingComparator:^NSComparisonResult(DCGuild *firstGuild, DCGuild *secondGuild) {
                BOOL firstIsDM = [firstGuild.name isEqualToString:@"Mensagens diretas"];
                BOOL secondIsDM = [secondGuild.name isEqualToString:@"Mensagens diretas"];
                if (firstIsDM != secondIsDM) return firstIsDM ? NSOrderedAscending : NSOrderedDescending;
                return [(firstGuild.name ?: @"") localizedCaseInsensitiveCompare:(secondGuild.name ?: @"")];
            }];
            DCServerCommunicator.sharedInstance.guilds = [sortedGuilds mutableCopy];
        }
        [self.tableView reloadData];

        if (!self.refreshControl) {
            self.refreshControl = UIRefreshControl.new;
            self.refreshControl.attributedTitle = [[NSAttributedString alloc] initWithString:@"Reconectar"];
            [self.refreshControl addTarget:self action:@selector(reconnect) forControlEvents:UIControlEventValueChanged];
            [self.tableView addSubview:self.refreshControl];
        }
    });
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Guild Cell" forIndexPath:indexPath];
    DCGuild *guild = DCServerCommunicator.sharedInstance.guilds[indexPath.row];

    cell.accessoryType = guild.unread ? UITableViewCellAccessoryDetailDisclosureButton : UITableViewCellAccessoryDisclosureIndicator;
    cell.textLabel.text = guild.name ?: @"Servidor";
    cell.textLabel.textColor = [UIColor colorWithWhite:0.94 alpha:1.0];
    cell.textLabel.font = [UIFont boldSystemFontOfSize:16.0];
    cell.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    cell.contentView.backgroundColor = cell.backgroundColor;
    cell.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
    cell.imageView.image = guild.icon;
    cell.imageView.contentMode = UIViewContentModeScaleAspectFill;
    cell.imageView.clipsToBounds = YES;
    cell.imageView.layer.cornerRadius = 20.0;
    cell.imageView.layer.masksToBounds = YES;
    UIView *selected = [[UIView alloc] initWithFrame:cell.bounds];
    selected.backgroundColor = [UIColor colorWithRed:48.0/255.0 green:51.0/255.0 blue:60.0/255.0 alpha:1.0];
    cell.selectedBackgroundView = selected;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    DCGuild *guild = DCServerCommunicator.sharedInstance.guilds[indexPath.row];
    if (guild != DCServerCommunicator.sharedInstance.selectedGuild) {
        DCServerCommunicator.sharedInstance.loadedUsers = NSMutableDictionary.new;
        DCServerCommunicator.sharedInstance.selectedGuild = guild;
    }

    DCChannelListViewController *channels = [[DCChannelListViewController alloc] initWithStyle:UITableViewStylePlain];
    channels.selectedGuild = guild;
    [self.navigationController pushViewController:channels animated:YES];
}

- (IBAction)joinGuildPrompt:(id)sender {
    (void)sender;
    UIAlertView *prompt = [[UIAlertView alloc] initWithTitle:@"Código de convite"
                                                      message:nil
                                                     delegate:self
                                            cancelButtonTitle:@"Cancelar"
                                            otherButtonTitles:@"Entrar", nil];
    prompt.alertViewStyle = UIAlertViewStylePlainTextInput;
    prompt.delegate = self;
    [prompt show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if ([[alertView buttonTitleAtIndex:buttonIndex] isEqualToString:@"Entrar"])
        [DCTools joinGuild:[alertView textFieldAtIndex:0].text];
}

- (void)reconnect {
    [DCServerCommunicator.sharedInstance reconnect];
    [self.refreshControl endRefreshing];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    (void)section;
    return DCServerCommunicator.sharedInstance.guilds.count;
}

@end
