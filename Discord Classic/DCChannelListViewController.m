//
//  DCChannelListViewController.m
//  Discord Classic
//

#import "DCChannelListViewController.h"
#import "DCChatViewController.h"
#import "DCServerCommunicator.h"
#import "DCGuild.h"
#import "DCChannel.h"

@implementation DCChannelListViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    UIColor *background = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    self.view.backgroundColor = background;
    self.tableView.backgroundColor = background;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    self.tableView.rowHeight = 50.0;
    [self.tableView registerClass:UITableViewCell.class forCellReuseIdentifier:@"Channel Cell"];

    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleMessageAck) name:@"MESSAGE ACK" object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(handleMessageAck) name:@"RELOAD CHANNEL LIST" object:nil];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.navigationItem.title = self.selectedGuild.name ?: @"Canais";
    DCServerCommunicator.sharedInstance.selectedChannel = nil;
    if ([self.selectedGuild.name isEqualToString:@"Mensagens diretas"])
        [self.selectedGuild.channels sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"lastMessageId" ascending:NO selector:@selector(localizedStandardCompare:)]]];
    [self.tableView reloadData];
}

- (void)handleMessageAck {
    dispatch_async(dispatch_get_main_queue(), ^{ [self.tableView reloadData]; });
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Channel Cell" forIndexPath:indexPath];
    DCChannel *channel = self.selectedGuild.channels[indexPath.row];
    cell.imageView.image = nil;
    cell.accessoryType = channel.unread ? UITableViewCellAccessoryDetailDisclosureButton : UITableViewCellAccessoryDisclosureIndicator;
    cell.textLabel.text = [(channel.type == 0 ? @"# " : @"") stringByAppendingString:(channel.name ?: @"canal")];
    cell.textLabel.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    cell.textLabel.font = [UIFont systemFontOfSize:15.0];
    cell.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    cell.contentView.backgroundColor = cell.backgroundColor;
    cell.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
    if ([channel.icon isKindOfClass:UIImage.class]) {
        cell.imageView.image = channel.icon;
        cell.imageView.contentMode = UIViewContentModeScaleAspectFill;
        cell.imageView.clipsToBounds = YES;
        cell.imageView.layer.cornerRadius = 16.0;
    }
    UIView *selected = [[UIView alloc] initWithFrame:cell.bounds];
    selected.backgroundColor = [UIColor colorWithRed:48.0/255.0 green:51.0/255.0 blue:60.0/255.0 alpha:1.0];
    cell.selectedBackgroundView = selected;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    DCChannel *channel = self.selectedGuild.channels[indexPath.row];
    DCServerCommunicator.sharedInstance.selectedChannel = channel;
    [channel ackMessage:channel.lastMessageId];
    [channel checkIfRead];

    DCChatViewController *chat = [[DCChatViewController alloc] init];
    chat.messages = NSMutableArray.new;
    chat.navigationItem.title = channel.type == 0 ? [@"#" stringByAppendingString:(channel.name ?: @"")] : (channel.name ?: @"Conversa");
    chat.viewingPresentTime = YES;
    [self.navigationController pushViewController:chat animated:YES];
    [chat getMessages:50 beforeMessage:nil];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    (void)section;
    return self.selectedGuild.channels.count;
}

@end
