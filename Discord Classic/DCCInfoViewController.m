//
//  DCCInfoViewController.m
//  Discord Classic
//

#import "DCCInfoViewController.h"
#import "DCServerCommunicator.h"
#import "DCChannel.h"

@implementation DCCInfoViewController

- (void)loadView {
    UIView *root = [[UIView alloc] initWithFrame:[UIScreen mainScreen].bounds];
    root.backgroundColor = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    UITableView *table = [[UITableView alloc] initWithFrame:root.bounds style:UITableViewStylePlain];
    table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    table.backgroundColor = root.backgroundColor;
    table.separatorColor = [UIColor colorWithWhite:0.22 alpha:1.0];
    table.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    table.dataSource = self;
    table.delegate = self;
    [root addSubview:table];
    self.tableView = table;
    self.view = root;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.title = @"Membros";
    [self.tableView registerClass:UITableViewCell.class forCellReuseIdentifier:@"Members Cell"];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    (void)section;
    return DCServerCommunicator.sharedInstance.selectedChannel.users.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Members Cell" forIndexPath:indexPath];
    id user = DCServerCommunicator.sharedInstance.selectedChannel.users[indexPath.row];
    cell.textLabel.text = [user valueForKey:@"globalName"] ?: [user valueForKey:@"username"] ?: @"Membro";
    cell.textLabel.textColor = [UIColor colorWithWhite:0.94 alpha:1.0];
    cell.backgroundColor = [UIColor colorWithRed:43.0/255.0 green:45.0/255.0 blue:49.0/255.0 alpha:1.0];
    cell.contentView.backgroundColor = cell.backgroundColor;
    return cell;
}

@end
